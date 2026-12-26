import AVFoundation
import Foundation

enum AudioPreparerError: LocalizedError {
    case badResponse
    case exportSessionUnavailable
    case exportFailed(String)

    var errorDescription: String? {
        switch self {
        case .badResponse:
            return "O endereço de mídia não retornou um arquivo válido."
        case .exportSessionUnavailable:
            return "O iPhone não conseguiu preparar o áudio deste formato."
        case .exportFailed(let reason):
            return "Falha ao extrair o áudio: \(reason)"
        }
    }
}

struct AudioPreparer {
    private let fileManager = FileManager.default

    func prepareRemote(_ media: ResolvedMedia) async throws -> URL {
        if media.isAudioOnly {
            return try await download(media.url, headers: media.httpHeaders)
        }

        let options: [String: Any]? = media.httpHeaders.isEmpty
            ? nil
            : ["AVURLAssetHTTPHeaderFieldsKey": media.httpHeaders]
        return try await exportAudio(from: AVURLAsset(url: media.url, options: options))
    }

    func prepareLocalFile(_ sourceURL: URL) async throws -> URL {
        let accessGranted = sourceURL.startAccessingSecurityScopedResource()
        defer {
            if accessGranted {
                sourceURL.stopAccessingSecurityScopedResource()
            }
        }

        if MediaURLClassifier.isDirectAudio(sourceURL) {
            let destination = temporaryURL(extension: sourceURL.pathExtension)
            try fileManager.copyItem(at: sourceURL, to: destination)
            return destination
        }

        return try await exportAudio(from: AVURLAsset(url: sourceURL))
    }

    private func download(_ url: URL, headers: [String: String]) async throws -> URL {
        var request = URLRequest(url: url)
        request.timeoutInterval = 180
        headers.forEach { request.setValue($1, forHTTPHeaderField: $0) }

        let (downloadedURL, response) = try await URLSession.shared.download(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw AudioPreparerError.badResponse
        }

        let fileExtension = url.pathExtension.isEmpty ? "m4a" : url.pathExtension
        let destination = temporaryURL(extension: fileExtension)
        try fileManager.moveItem(at: downloadedURL, to: destination)
        return destination
    }

    private func exportAudio(from asset: AVAsset) async throws -> URL {
        guard let exporter = AVAssetExportSession(
            asset: asset,
            presetName: AVAssetExportPresetAppleM4A
        ) else {
            throw AudioPreparerError.exportSessionUnavailable
        }

        let destination = temporaryURL(extension: "m4a")
        exporter.outputURL = destination
        exporter.outputFileType = .m4a
        exporter.shouldOptimizeForNetworkUse = false

        return try await withCheckedThrowingContinuation { continuation in
            exporter.exportAsynchronously {
                switch exporter.status {
                case .completed:
                    continuation.resume(returning: destination)
                case .failed:
                    continuation.resume(
                        throwing: AudioPreparerError.exportFailed(
                            exporter.error?.localizedDescription ?? "erro desconhecido"
                        )
                    )
                case .cancelled:
                    continuation.resume(throwing: CancellationError())
                default:
                    continuation.resume(
                        throwing: AudioPreparerError.exportFailed("exportação interrompida")
                    )
                }
            }
        }
    }

    private func temporaryURL(extension fileExtension: String) -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("social-transcriber-\(UUID().uuidString)")
            .appendingPathExtension(fileExtension)
    }
}
