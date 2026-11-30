# Google Play Protect blocks installing Artemis LTS

_Status as of 2026-11-30._

## Summary

- `v1.0.0-rc.1` can't be installed the normal way (tapping the APK in a file manager or browser) on an Android 15
  phone with Google Play Protect. The installer only says **"App not installed"**. With one test build, Play Protect
  showed **"App blocked to protect your device"** ("This app can request access to sensitive data. This can increase
  the risk of identity theft or financial fraud"), with only an OK button.
- The APK itself is valid: see [What was checked](#what-was-checked).
- A Play Protect appeal was filed with Google on 2026-11-30. Google doesn't reply to these appeals; the only way to
  see the outcome is to try installing again.
- **The project is paused until then.** If the block isn't lifted, the project stops at rc.1, with no stable release
  ([DECISIONS](DECISIONS.md) row 12).

## What was checked

- **Signature:** the published APKs are signed with the certificate in the README
  (`F2:7B:D1:2C:…:40:DF:4D:7A`), and their SHA-256 sums match `SHA256SUMS`.
- **APK structure:** resource table stored uncompressed and aligned, native libraries packed normally, v1/v2/v3
  signatures present, no required libraries or features beyond OpenGL ES 3.0.
- **Emulators:** the published universal APK installs and starts on Android 11, 14 and 15 emulators (Google APIs
  images, which have no Play Store), also with Artemis v20.2.6 already installed, so side-by-side install works.
- **The affected phone:** `adb install` of the same APK succeeds and the app starts.

## What the device log shows

When the APK is installed by tapping it:

1. Android developer verification (the Play Store's "ADV" verifier) **allows** the app.
2. Play Protect's install-time scan returns a cloud verdict that the installer turns into a **reject**. Android
   aborts with `INSTALL_FAILED_VERIFICATION_FAILURE`, and the installer shows "App not installed".

Allowing Play Protect to send unknown apps to Google ("Improve harmful app detection") didn't change the result.

## Likely cause (not confirmed)

Google's [guidance for Play Protect warnings](https://developers.google.com/android/play-protect/warning-dev-guidance)
says that, in select markets, **sideloaded apps that declare high-risk capabilities are blocked at install**
("App blocked to protect your device"). The listed capabilities include accessibility services.

- Artemis, and so Artemis LTS, declares an accessibility service
  (`com.limelight.KeyboardAccessibilityService`). It only forwards hardware-keyboard shortcuts to the host during a
  stream, but its declaration (`res/xml/keyboard_accessibility_service.xml`) asks for more than that: window content
  and all event types.
- A test build **without** the accessibility service was still blocked, this time with the "App blocked to protect
  your device" dialog. Other candidates, not confirmed:
  - `CAPTURE_KEYBOARD`, from upstream Moonlight's Android 16.1 keyboard-capture support.
  - `READ_PHONE_STATE`, `READ_EXTERNAL_STORAGE` and `WRITE_EXTERNAL_STORAGE`. They aren't in the app's own manifest:
    the build adds them implicitly because a bundled library declares no target SDK. The app doesn't need them.
- Artemis declares the same accessibility service. Whether the original Artemis APK is blocked too wasn't tested.

## Workaround (tested)

Install from a computer with adb: enable USB debugging on the device, then run
`adb install ArtemisLTS-1.0.0-rc.1-<abi>.apk`.

## If the project resumes

Not started, listed for reference:

- Remove the unused implied permissions (`tools:node="remove"` in the manifest).
- Narrow the accessibility service declaration to key filtering for this app only.
- Check whether the resulting build installs normally, and appeal again with the new APK if needed.
