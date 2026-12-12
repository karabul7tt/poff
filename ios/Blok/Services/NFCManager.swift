import Foundation
import Combine

#if canImport(CoreNFC)
import CoreNFC
#endif

final class NFCManager: NSObject, ObservableObject {
    enum ScanMode {
        case read
        case write(serialNumber: String)
    }

    @Published var isScanning: Bool = false
    @Published var lastErrorMessage: String?

    var isHardwareSupported: Bool {
        #if targetEnvironment(simulator)
        return false
        #elseif canImport(CoreNFC)
        return NFCNDEFReaderSession.readingAvailable
        #else
        return false
        #endif
    }

    #if canImport(CoreNFC)
    private var session: NFCNDEFReaderSession?
    #endif
    private var activeMode: ScanMode = .read
    private var onReadSuccess: ((BlokCrypto.ParsedPayload) -> Void)?
    private var onWriteSuccess: ((String) -> Void)?

    /// Blok cihazını okumak için NFC oturumu başlatır.
    func startReadScan(
        alertMessage: String = "iPhone'unun üst kısmını Blok'a yaklaştır",
        onSuccess: @escaping (BlokCrypto.ParsedPayload) -> Void
    ) {
        lastErrorMessage = nil

        #if targetEnvironment(simulator)
        lastErrorMessage = "Simülatörde fiziksel NFC donanımı yok. Test butonunu kullanabilirsin."
        return
        #elseif canImport(CoreNFC)
        guard NFCNDEFReaderSession.readingAvailable else {
            lastErrorMessage = "Bu cihazda NFC okuyucu desteklenmiyor."
            return
        }
        activeMode = .read
        onReadSuccess = onSuccess
        onWriteSuccess = nil

        let reader = NFCNDEFReaderSession(delegate: self, queue: nil, invalidateAfterFirstRead: true)
        reader.alertMessage = alertMessage
        session = reader
        isScanning = true
        reader.begin()
        #else
        lastErrorMessage = "CoreNFC bu platformda kullanılamıyor."
        #endif
    }

    /// Üretici Modu: Boş bir NTAG215 çipine imzalı Blok kimliği yazar.
    func startWriteProvisioning(
        serialNumber: String,
        onSuccess: @escaping (String) -> Void
    ) {
        lastErrorMessage = nil

        #if targetEnvironment(simulator)
        lastErrorMessage = "NFC çip yazma işlemi fiziksel bir iPhone gerektirir."
        return
        #elseif canImport(CoreNFC)
        guard NFCNDEFReaderSession.readingAvailable else {
            lastErrorMessage = "Bu cihazda NFC yazma desteklenmiyor."
            return
        }
        activeMode = .write(serialNumber: BlokCrypto.normalizeSerial(serialNumber))
        onReadSuccess = nil
        onWriteSuccess = onSuccess

        let reader = NFCNDEFReaderSession(delegate: self, queue: nil, invalidateAfterFirstRead: false)
        reader.alertMessage = "Boş NTAG215 çipi iPhone'un üst kısmına yaklaştır (\(serialNumber))"
        session = reader
        isScanning = true
        reader.begin()
        #else
        lastErrorMessage = "CoreNFC bu platformda kullanılamıyor."
        #endif
    }
}

#if canImport(CoreNFC)
extension NFCManager: NFCNDEFReaderSessionDelegate {
    func readerSessionDidBecomeActive(_ session: NFCNDEFReaderSession) {
        DispatchQueue.main.async {
            self.isScanning = true
        }
    }

    func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) {
        DispatchQueue.main.async {
            self.isScanning = false
            self.session = nil
            let nsError = error as NSError
            // Kullanıcı iptali (200) veya ilk okuma sonrası normal kapanış (204) hata değildir
            if nsError.code != NFCReaderError.readerSessionInvalidationErrorUserCanceled.rawValue &&
                nsError.code != NFCReaderError.readerSessionInvalidationErrorFirstNDEFTagRead.rawValue {
                self.lastErrorMessage = error.localizedDescription
            }
        }
    }

    func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {
        guard case .read = activeMode else { return }
        handleReadMessages(messages, session: session)
    }

    func readerSession(_ session: NFCNDEFReaderSession, didDetect tags: [NFCNDEFTag]) {
        guard let tag = tags.first else { return }

        session.connect(to: tag) { [weak self] error in
            guard let self else { return }
            if let error {
                session.invalidate(errorMessage: "Bağlantı hatası: \(error.localizedDescription)")
                return
            }

            switch self.activeMode {
            case .read:
                tag.readNDEF { message, readError in
                    if let readError {
                        session.invalidate(errorMessage: "Okuma hatası: \(readError.localizedDescription)")
                        return
                    }
                    guard let message else {
                        session.invalidate(errorMessage: "Geçersiz veya boş NFC etiketi.")
                        return
                    }
                    self.handleReadMessages([message], session: session)
                }

            case .write(let serial):
                tag.queryNDEFStatus { status, _, queryError in
                    if let queryError {
                        session.invalidate(errorMessage: "Etiket kontrol hatası: \(queryError.localizedDescription)")
                        return
                    }
                    guard status == .readWrite else {
                        session.invalidate(errorMessage: "Bu NFC etiketi yazılabilir değil.")
                        return
                    }

                    let uriString = BlokCrypto.makeSignedURI(serialNumber: serial)
                    guard let url = URL(string: uriString),
                          let payload = NFCNDEFPayload.wellKnownTypeURIPayload(url: url) else {
                        session.invalidate(errorMessage: "İmza paketi oluşturulamadı.")
                        return
                    }
                    let message = NFCNDEFMessage(records: [payload])
                    tag.writeNDEF(message) { writeError in
                        if let writeError {
                            session.invalidate(errorMessage: "Yazma başarısız: \(writeError.localizedDescription)")
                            return
                        }
                        session.alertMessage = "Blok \(serial) başarıyla kodlandı!"
                        session.invalidate()
                        DispatchQueue.main.async {
                            self.onWriteSuccess?(uriString)
                        }
                    }
                }
            }
        }
    }

    private func handleReadMessages(_ messages: [NFCNDEFMessage], session: NFCNDEFReaderSession) {
        for message in messages {
            for record in message.records {
                if let url = record.wellKnownTypeURIPayload()?.absoluteString,
                   let parsed = BlokCrypto.verifyPayload(url) {
                    session.alertMessage = "Blok doğrulandı (\(parsed.serialNumber))"
                    session.invalidate()
                    DispatchQueue.main.async {
                        self.onReadSuccess?(parsed)
                    }
                    return
                }
                if let text = String(data: record.payload, encoding: .utf8),
                   let parsed = BlokCrypto.verifyPayload(text) {
                    session.alertMessage = "Blok doğrulandı (\(parsed.serialNumber))"
                    session.invalidate()
                    DispatchQueue.main.async {
                        self.onReadSuccess?(parsed)
                    }
                    return
                }
            }
        }
        session.invalidate(errorMessage: "Bu NFC etiketi onaylı bir Blok cihazı değil.")
    }
}
#endif
