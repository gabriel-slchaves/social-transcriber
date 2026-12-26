# Social Transcriber

**On-device, open-source transcription for iPhone.** Paste a public media link, or import audio/video from Files or Photos. Media preparation and Whisper inference run locally on the iPhone.

## Privacy and cost model

- No backend, cloud transcription API, analytics, user account, database, or telemetry.
- Whisper runs on-device using WhisperKit/Core ML.
- Audio extracted from a URL is downloaded directly to the iPhone, then transcribed locally.
- Imported files from Files or Photos are handled locally.
- Transcripts and history are stored in the app's Documents directory.
- The Whisper model is downloaded once from its public model repository; later transcription can run offline for imported files.
- Network is required to fetch a remote URL and for the first model download. Local means audio processing and inference do not leave the device; the source platform still receives a normal request for the media.

## Input methods

1. Paste a public link in the app.
2. Import an audio or video file from the iOS Files picker.
3. Select a video from the iOS Photos picker.

When a social platform blocks extraction, save/export the media to Files or Photos and import it. Private/login-gated posts, DRM-protected streams, expiring links, and platform changes may prevent link extraction. The app does not ask for social-account passwords and does not bypass DRM.

Local file preparation uses AVFoundation to convert media to M4A before transcription. Common audio and video files are supported when iOS can decode them.

## Build requirements

- macOS 14+
- Xcode 16+
- iOS 16+
- XcodeGen

Install XcodeGen with Homebrew, run `xcodegen generate`, open `SocialTranscriber.xcodeproj`, select your iPhone, set your Apple Account under Signing & Capabilities, and build/run.

## Install outside the App Store

For personal use without the paid Apple Developer Program, use [SideStore](https://sidestore.io/) and [iloader](https://iloader.app/) from a computer:

1. On Fedora, install `usbmuxd` and the compatible iloader RPM.
2. Connect the iPhone by USB, trust the computer, and use iloader to install SideStore.
3. Configure SideStore on iPhone and install a signed IPA.
4. With a free Apple account, sideloaded apps require periodic re-signing (typically every 7 days). SideStore can refresh over Wi-Fi using its local VPN workflow.

See the [SideStore prerequisites](https://docs.sidestore.io/docs/installation/prerequisites) and [installation guide](https://docs.sidestore.io/docs/installation/install).

## GitHub Actions build

The workflow builds an unsigned device IPA on a macOS runner and uploads it as the `SocialTranscriber-unsigned-ipa` workflow artifact. The IPA must be signed for your device by SideStore/iloader; iOS cannot install an unsigned IPA directly.

## Open-source components

- [WhisperKit / Argmax Open-Source SDK](https://github.com/argmaxinc/argmax-oss-swift) — MIT
- [YouTubeKit](https://github.com/alexeichhorn/YouTubeKit) — MIT
- [SwiftStreamExtractor](https://github.com/tgeselle/SwiftStreamExtractor) — MIT

The app itself is licensed under MIT. See upstream projects for their current licenses and notices.

## Status

The first source version, local Files/Photos import flows, basic tests, and unsigned IPA workflow are committed. A successful macOS/Xcode build and on-device verification are still required before calling a release tested.
