import Foundation
import CryptoKit

/// Blok NFC çipleri için kriptografik imzalama ve doğrulama.
/// Üretim öncesinde `signingSecret` değerini kendi gizli anahtarınla değiştir
/// (ileride App Store sürümünde sunucu tabanlı aktivasyona taşınabilir).
enum BlokCrypto {
    private static let schemePrefix = "poff://v1/"
    // Üretime geçerken benzersiz gizli anahtar kullanın
    private static let signingSecret = "POFF-V1-DEV-SECRET-CHANGE-BEFORE-RELEASE-2026"

    struct ParsedPayload: Equatable {
        let serialNumber: String
        let signature: String
    }

    /// Yeni bir NTAG215 çipine yazılacak imzalı NDEF URI üretir.
    /// Örnek: `blok://v1/BLK-0001/9a4f1c2e8b10`
    static func makeSignedURI(serialNumber: String) -> String {
        let normalized = normalizeSerial(serialNumber)
        let sig = computeSignature(for: normalized)
        return "\(schemePrefix)\(normalized)/\(sig)"
    }

    /// Okunan NDEF metnini ayrıştırır ve Blok imzasını doğrular.
    static func verifyPayload(_ rawString: String) -> ParsedPayload? {
        let trimmed = rawString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix(schemePrefix) else { return nil }

        let remainder = String(trimmed.dropFirst(schemePrefix.count))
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
        // İlk 6 byte (12 hex karakter) NTAG215 bellek boyutu için kompakt ve güvenli
        return mac.prefix(6).map { String(format: "%02x", $0) }.joined()
    }
}
