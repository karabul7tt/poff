import Foundation
import CryptoKit

/// poff NFC çipleri için kriptografik imzalama ve doğrulama.
/// Hem `https://poff.com.tr/t/<SERIAL>/<SIG>` (uygulama yüklü değilse poff.com.tr'yi açar)
/// hem de `poff://v1/<SERIAL>/<SIG>` formatlarını destekler.
enum PoffCrypto {
    private static let universalPrefix = "https://poff.com.tr/t/"
    private static let legacySchemePrefix = "poff://v1/"
    // App Store yayını öncesi benzersiz gizli anahtar ile değiştirin
    private static let signingSecret = "POFF-V1-DEV-SECRET-CHANGE-BEFORE-RELEASE-2026"

    struct ParsedPayload: Equatable {
        let serialNumber: String
        let signature: String
    }

    /// Yeni bir NTAG215 çipine yazılacak imzalı Universal Link URI üretir.
    /// Örnek: `https://poff.com.tr/t/POFF-0001/a9f3c21e8b40`
    static func makeSignedURI(serialNumber: String) -> String {
        let normalized = normalizeSerial(serialNumber)
        let sig = computeSignature(for: normalized)
        return "\(universalPrefix)\(normalized)/\(sig)"
    }

    /// Okunan NDEF kaydını ayrıştırır ve poff imzasını doğrular.
    static func verifyPayload(_ rawString: String) -> ParsedPayload? {
        let trimmed = rawString.trimmingCharacters(in: .whitespacesAndNewlines)

        let remainder: String
        if trimmed.hasPrefix(universalPrefix) {
            remainder = String(trimmed.dropFirst(universalPrefix.count))
        } else if trimmed.hasPrefix(legacySchemePrefix) {
            remainder = String(trimmed.dropFirst(legacySchemePrefix.count))
        } else {
            return nil
        }

        let parts = remainder.split(separator: "/").map(String.init)
        guard parts.count == 2 else { return nil }

        let serial = normalizeSerial(parts[0])
        let providedSig = parts[1].lowercased()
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
