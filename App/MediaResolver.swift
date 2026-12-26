import Foundation
import StreamExtractor
import YouTubeKit

struct ResolvedMedia {
    let url: URL
    let httpHeaders: [String: String]
    let isAudioOnly: Bool
}

enum MediaResolverError: LocalizedError {
    case noAudioStream
    case unsupportedPage

    var errorDescription: String? {
        switch self {
        case .noAudioStream:
            return "O YouTube não disponibilizou um fluxo de áudio compatível para este vídeo."
        case .unsupportedPage:
            return "Esta página não expõe uma mídia que possa ser extraída localmente. Salve o vídeo no iPhone e importe-o por Fotos ou Arquivos."
        }
    }
}

struct MediaResolver {
    func resolve(_ pageURL: URL) async throws -> ResolvedMedia {
        if MediaURLClassifier.isDirectAudio(pageURL) {
            return ResolvedMedia(url: pageURL, httpHeaders: [:], isAudioOnly: true)
        }

        if MediaURLClassifier.isDirectVideo(pageURL) {
            return ResolvedMedia(url: pageURL, httpHeaders: [:], isAudioOnly: false)
        }

        if MediaURLClassifier.isYouTube(pageURL) {
            // Local-only mode: never use YouTubeKit's optional remote extraction service.
            let video = YouTube(url: pageURL, methods: [.local])
            let streams = try await video.streams

            guard let stream = streams
                .filterAudioOnly()
                .filter({ $0.fileExtension == .m4a })
                .highestAudioBitrateStream()
            else {
                throw MediaResolverError.noAudioStream
            }

            try await stream.waitUntilAvailable()
            return ResolvedMedia(url: stream.url, httpHeaders: [:], isAudioOnly: true)
        }

        do {
            let stream = try await StreamExtractor().bestStream(for: pageURL)
            return ResolvedMedia(url: stream.url, httpHeaders: stream.httpHeaders, isAudioOnly: false)
        } catch {
            throw MediaResolverError.unsupportedPage
        }
    }
}
