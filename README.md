# Social Transcriber

**On-device, open-source transcription for iPhone.** Paste or import a public media link, extract the audio on the device, and transcribe it with WhisperKit locally.

- No transcription API, cloud worker, database, analytics, or account.
- Whisper inference runs on the iPhone using Core ML / Apple hardware acceleration.
- Media extraction and conversion run on the device.
- Transcripts and history remain in the app's local Documents directory.
- The Whisper model is downloaded once on first use; after it is cached, transcription can run offline for imported files.

## Current scope

The first iOS build supports:
- YouTube URLs through the local-only extraction mode of YouTubeKit.
- Other public pages through SwiftStreamExtractor's native HTML/WebKit extractors, when the page exposes a downloadable media stream.
- Direct audio/video URLs.
- Audio/video files imported from Files.

No extractor can promise every social platform. Private/login-gated posts, DRM, expiring streams, and platform changes may prevent extraction. The app never asks for social-account passwords and does not bypass DRM.

## Build

Requirements:
- Xcode 16+
- iOS 16+
- An Apple Account (free account is enough for personal sideloading)

1. Install [XcodeGen](https://github.com/yonaskolb/XcodeGen).
2. Run `xcodegen generate` in this repository.
3. Open `SocialTranscriber.xcodeproj` in Xcode.
4. Select your iPhone and a Personal Team under Signing & Capabilities.
5. Build and run.

The first transcription downloads the selected WhisperKit model from its public model repository. This is a one-time model download; media is fetched directly by the iPhone and transcription stays on-device.

## Install without the App Store (Fedora)

For a free personal installation, use [SideStore](https://sidestore.io/) and [iloader](https://iloader.app/):

1. Install `usbmuxd` and the Fedora RPM for iloader.
2. Connect the iPhone by USB, trust the computer, and use iloader to install SideStore.
3. Finish SideStore setup on the iPhone and install the IPA produced by the GitHub Actions workflow.
4. A free Apple signing profile expires after seven days. SideStore can refresh it on the iPhone using LocalDevVPN; keep SideStore and LocalDevVPN available.

See the official [SideStore prerequisites](https://docs.sidestore.io/docs/installation/prerequisites) and [installation guide](https://docs.sidestore.io/docs/installation/install). SideStore's initial installation requires a computer; routine refreshes can be done on the iPhone.

## Build an unsigned IPA

The GitHub Actions workflow builds an unsigned device IPA on a macOS runner. Download the `SocialTranscriber-unsigned-ipa` workflow artifact and import it with iloader / SideStore. The IPA must be signed for your device by the sideloading tool; an unsigned IPA cannot be installed directly by iOS.

## Privacy

The app has no backend and no telemetry. Network access is used only to:
- request the media page/stream you submit;
- download the Whisper model the first time you select it;
- resolve Swift package dependencies during development/build.

Audio files, model execution, transcript text, and history stay on the iPhone. If a source platform itself receives your request, that is ordinary access to the source page, not an upload to this project.

## Open-source components

- [WhisperKit / Argmax Open-Source SDK](https://github.com/argmaxinc/argmax-oss-swift) — MIT
- [YouTubeKit](https://github.com/alexeichhorn/YouTubeKit) — MIT
- [SwiftStreamExtractor](https://github.com/tgeselle/SwiftStreamExtractor) — MIT

See each dependency for its license and attribution terms. This repository is MIT-licensed.

## Status

The source project and CI build configuration are being established. A successful iOS build and on-device tests are required before calling a release fully verified.
