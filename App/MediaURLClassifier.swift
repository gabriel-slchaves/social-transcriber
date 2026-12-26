import Foundation

enum MediaURLClassifier {
    private static let audioExtensions: Set<String> = [
        "m4a", "mp3", "wav", "aac", "aif", "aiff", "caf", "flac", "ogg"
    ]

    private static let videoExtensions: Set<String> = [
        "mp4", "m4v", "mov", "m3u8", "3gp"
    ]

    static func normalizedURL(from text: String) -> URL? {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return nil }

        let candidate = cleaned.contains("://") ? cleaned : "https://\(cleaned)"
        guard
            let components = URLComponents(string: candidate),
            components.scheme?.lowercased() == "https",
            let host = components.host,
            host.contains("."),
            let url = components.url
        else {
            return nil
        }

        return url
    }

    static func isYouTube(_ url: URL) -> Bool {
        let host = (url.host ?? "").lowercased()
        return host == "youtu.be"
            || host == "youtube.com"
            || host.hasSuffix(".youtube.com")
            || host == "youtube-nocookie.com"
            || host.hasSuffix(".youtube-nocookie.com")
    }

    static func isDirectAudio(_ url: URL) -> Bool {
        audioExtensions.contains(url.pathExtension.lowercased())
    }

    static func isDirectVideo(_ url: URL) -> Bool {
        videoExtensions.contains(url.pathExtension.lowercased())
    }

    static func isDirectMedia(_ url: URL) -> Bool {
        isDirectAudio(url) || isDirectVideo(url)
    }
}
