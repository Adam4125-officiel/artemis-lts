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
- [ ] C4. 3D mode (LiteRT/OpenCV depth model) still works.

## U. Updates (after phase 7)
- [ ] U1. "Update available" shows for a newer release; install keeps pairing and settings.
- [ ] U2. An APK signed with a different key is refused by the in-app updater.

## P. Platform update (phase 5: target 36, AGP 9.4, OkHttp 5)
Use a **release** build (RC): only release builds go through R8, whose settings changed. Test on Android 15 or 16
where possible (edge-to-edge and back changes only show there), and one older phone (Android 10–14) for regressions.
- [ ] P1. Insets, every screen, phone portrait and landscape, gesture and 3-button navigation, a device with a
      camera cutout: PC list, app list, add PC, streaming settings (top and bottom of the list), profiles, edit
      profile, help page, debug info. Nothing under the status bar, navigation bar or cutout; no double gaps.
- [ ] P2. Stream, full-screen option on (default): picture fills the screen; with "stretch" off it stays out of the
      cutout; with "stretch" on it may use the cutout. Bars hidden; swiping them in doesn't resize the picture.
- [ ] P3. Stream, full-screen option off, and in split-screen / freeform: picture, on-screen controller, floating
      menu button and performance overlay are not under the bars; drag the floating button to each edge.
- [ ] P4. Back in the stream: gamepad B / Back, TV remote Back, phone Back gesture and button; in-stream menu opens
      and closes as before; back-to-quit still works. Back in settings and help (web page back, then close).
- [ ] P5. Orientation: phone (landscape lock and auto-orientation option), tablet (stream stays landscape-locked),
      Android TV.
- [ ] P6. Controllers: Xbox (Bluetooth and USB, incl. Series X|S over USB), PlayStation (LED colour from the host,
      rumble, motion), 8BitDo; rumble on Android 12+; unplug/replug during a stream (no crash or freeze).
- [ ] P7. Keyboard: '+' key, F13–F24 if available, Print Screen; meta/Windows key capture on Android 16.1+.
- [ ] P8. Network paths (OkHttp 5): pair by PIN and OTP, PC list online/offline status, app list, box art, launch,
      resume, quit, clipboard sync both ways. Also with IPv6 and with a host that is offline.
- [ ] P9. External display mode: control screen not under the cutout; notification brings it back.
