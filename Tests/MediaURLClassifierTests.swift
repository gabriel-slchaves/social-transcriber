import XCTest
@testable import SocialTranscriber

final class MediaURLClassifierTests: XCTestCase {
    func testNormalizesURLWithoutScheme() {
        let url = MediaURLClassifier.normalizedURL(from: "youtu.be/dQw4w9WgXcQ")
        XCTAssertEqual(url?.scheme, "https")
        XCTAssertEqual(url?.host, "youtu.be")
    }

    func testRecognizesYouTubeShortLinks() {
        let url = URL(string: "https://youtu.be/dQw4w9WgXcQ")!
        XCTAssertTrue(MediaURLClassifier.isYouTube(url))
    }

    func testRecognizesYouTubeWatchLinks() {
        let url = URL(string: "https://www.youtube.com/watch?v=dQw4w9WgXcQ")!
        XCTAssertTrue(MediaURLClassifier.isYouTube(url))
    }

    func testRecognizesDirectAudioAndVideo() {
        XCTAssertTrue(MediaURLClassifier.isDirectAudio(URL(string: "https://cdn.example.com/speech.m4a")!))
        XCTAssertTrue(MediaURLClassifier.isDirectVideo(URL(string: "https://cdn.example.com/clip.mp4")!))
    }

    func testRejectsNonHTTPSURLs() {
        XCTAssertNil(MediaURLClassifier.normalizedURL(from: "javascript:alert(1)"))
        XCTAssertNil(MediaURLClassifier.normalizedURL(from: "file:///etc/passwd"))
    }
}
