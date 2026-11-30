# Manual test checklist (owner's devices)

Generic reference setup: Android phone (recent Android), optionally an Android TV/handheld; host = apollo-lts
(primary) and stock Apollo/Sunshine (compatibility). Fill in results in PRs/release notes without personal data.

## A. Install & identity
- [ ] A1. Signed APK installs alongside the original Artemis; app name and icon distinguish them.
- [ ] A2. Pair with apollo-lts by PIN and by OTP; pairing survives an app update.

## B. Streaming
- [ ] B1. Desktop and a game stream: video (H.264/HEVC/AV1 where supported), audio, touch, mouse, keyboard.
- [ ] B2. Controllers: Xbox, PlayStation, 8BitDo; rumble; LED.
- [ ] B3. HDR stream (if device supports it).
- [ ] B4. 30+ min session without crash; reconnect after Wi-Fi drop.

## C. Artemis features with apollo-lts
- [ ] C1. Virtual display request (resolution/refresh match device).
- [ ] C2. Clipboard sync both ways; server commands.
- [ ] C3. Per-client permissions respected (restricted client stays restricted).
- [ ] C4. Upscaling / image features (LiteRT/OpenCV) still work.

## U. Updates (after phase 7)
- [ ] U1. "Update available" shows for a newer release; install keeps pairing and settings.
- [ ] U2. An APK signed with a different key is refused by the in-app updater.
