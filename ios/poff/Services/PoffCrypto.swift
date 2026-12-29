import Foundation
import CryptoKit

/// poff NFC çipleri için kriptografik imzalama ve doğrulama.
/// Hem `https://poff.com.tr/t/<SERIAL>/<SIG>` (uygulama yüklü değilse poff.com.tr'yi açar)
/// hem de `poff://v1/<SERIAL>/<SIG>` formatlarını destekler.
enum PoffCrypto {
    private static let canonicalUniversalPrefix = "https://www.poff.com.tr/t/"
    private static let bareUniversalPrefix = "https://poff.com.tr/t/"
    private static let legacySchemePrefix = "poff://v1/"
    // App Store yayını öncesi benzersiz gizli anahtar ile değiştirin
    private static let signingSecret = "POFF-V1-DEV-SECRET-CHANGE-BEFORE-RELEASE-2026"

    struct ParsedPayload: Equatable {
        let serialNumber: String
        let signature: String
    }

    /// Yeni bir NFC çipine yazılacak imzalı Universal Link URI üretir.
    /// Redirect olmaması için doğrudan HTTP 200 dönen `www.poff.com.tr` alanını kullanır.
    /// Örnek: `https://www.poff.com.tr/t/POFF-0001/a9f3c21e8b40`
    static func makeSignedURI(serialNumber: String) -> String {
        let normalized = normalizeSerial(serialNumber)
        let sig = computeSignature(for: normalized)
        return "\(canonicalUniversalPrefix)\(normalized)/\(sig)"
    }

    /// Okunan NDEF kaydını veya Universal Link URL'sini ayrıştırır ve poff imzasını doğrular.
    static func verifyPayload(_ rawString: String) -> ParsedPayload? {
        let trimmed = rawString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        var serialRaw: String?
        var sigRaw: String?

        if let url = URL(string: trimmed) {
            let scheme = (url.scheme ?? "").lowercased()
            let host = (url.host ?? "").lowercased()
            let comps = url.pathComponents.filter { $0 != "/" }

            if (scheme == "https" || scheme == "http"),
               (host == "poff.com.tr" || host == "www.poff.com.tr"),
               comps.count >= 3,
               comps[0].lowercased() == "t" {
                serialRaw = comps[1]
                sigRaw = comps[2]
            } else if scheme == "poff", host == "v1", comps.count >= 2 {
                serialRaw = comps[0]
                sigRaw = comps[1]
            }
        }

        guard let rawS = serialRaw, let rawSig = sigRaw else {
            return nil
        }

        let serial = normalizeSerial(rawS)
        let providedSig = rawSig.lowercased()
        let expectedSig = computeSignature(for: serial)

        guard !serial.isEmpty, providedSig == expectedSig else {
            return nil
        }
        return ParsedPayload(serialNumber: serial, signature: providedSig)
    }

    static func normalizeSerial(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
    }

    private static func computeSignature(for serial: String) -> String {
        let key = SymmetricKey(data: Data(signingSecret.utf8))
        let mac = HMAC<SHA256>.authenticationCode(for: Data(serial.utf8), using: key)
        return mac.prefix(6).map { String(format: "%02x", $0) }.joined()
    }
}
