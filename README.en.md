# AutoSidecar Companion 0.2.1 · Developer preview

[繁體中文](README.md) · English

The Mac app and iPad receiver support Traditional Chinese and English and follow the language setting on each device.

**Turn your iPad into a wired extended display for your Mac. A single USB-C data cable carries the desktop and audio.**

- **Mac audio through your iPad.** Streams uncompressed 48 kHz stereo PCM over USB. Listen through the iPad speakers or your selected headphones, and adjust volume in macOS.
- **Adaptive display settings.** Uses the connected iPad’s built-in raster, orientation, and reported refresh capability, up to 120 Hz. Low Power Mode or serious thermal pressure caps it at 60 Hz. Repeated transport drops can lower a high-refresh session to 60 Hz; reconnect to retry high refresh.
- **Automatic color.** Uses HDR10 when both ends are eligible, SDR Display P3 when a current receiver reports a wide-gamut panel, otherwise sRGB. Choosing a gamut is not physical display calibration.

**Use the keyboard and mouse connected to your Mac for the high-refresh desktop.** Touchscreen control at high refresh still needs testing on physical devices in the public Companion build.

## Downloads

[Download AutoSidecar Companion source (ZIP)](https://github.com/azx4121/AutoSidecar-Companion/archive/main.zip)

**This is a source developer preview, not a ready-to-install public release.** Update both apps for SDR wide-gamut negotiation. Older receivers still negotiate native size and compatible color. Sign your own receiver in Xcode; personal-device profiles are not distributed.

**Planned release setup.** Open the Mac installer → scan the setup QR code with the iPad camera and open the installed receiver → plug in USB-C, check the pairing codes, and approve the macOS permission prompts. The Mac installer includes the audio component. Public distribution and first-time setup testing on physical devices are pending.

![A MacBook and iPad connected by one USB-C cable, each showing its own desktop](docs/images/usb-c-desk.webp)

*Illustration of a single-cable extended desktop.*

## Switch between high refresh and standard mode on the iPad (Mac mini prototype)

**Tapping or dragging on the Mac desktop with the iPad touchscreen is currently unsupported in high-refresh mode.** You can still tap the mode button in the upper-right corner.

- **From high refresh to standard mode.** To use touch on the Mac, tap **Sidecar 觸控** (Sidecar Touch) in the upper-right corner of the iPad to switch to the native wired Sidecar mode at 60 Hz.
- **From standard mode back to high refresh.** Tap **高刷模式** (High Refresh) in the upper-right corner to return to the high-refresh Retina desktop over USB.

<p align="center">
  <img src="docs/images/ipad-in-high-refresh.webp" width="350" alt="Sidecar Touch button in the upper-right corner of the high-refresh desktop">
  <img src="docs/images/ipad-in-standard-mode.webp" width="350" alt="High Refresh button in the upper-right corner of the standard Sidecar desktop">
</p>

*Sample desktops illustrate the button labels and positions in the Mac mini prototype.*

**In the public Companion build**, use **Display → Match the iPad’s refresh rate** in the Mac menu bar. Switch it on to negotiate the refresh rate with the iPad, or off to cap the Companion stream at 60 Hz.

## Requirements

- **Mac** with macOS 14 or later. HDR10 requires macOS 26 or later, compatible capture and encoding on the Mac, and an HDR10-capable iPad receiver.
- **iPad** with iPadOS 17 or later. Connect it using a USB-C cable that supports data transfer.
- **Virtual display.** Companion creates its own virtual display. BetterDisplay is optional.
- **Build tools** include full Xcode, the Swift 6 toolchain, the macOS and iOS SDKs, and Python 3. This version was built with Xcode 27.2.

## Build the developer preview

Run these commands from the repository root. If the active developer directory points to Command Line Tools, run `export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` in the same terminal first. Adjust the path if Xcode is installed elsewhere.

```sh
python3 build-mac.py dist/AutoSidecar-Companion.pkg
```

The Mac build includes both Apple silicon and Intel binaries by default. Pass `--arch arm64` to build for Apple silicon only. The Mac app uses ad hoc signing by default, and the package is unsigned for local development. Next, install the receiver directly to your iPad from Xcode.

## Install and pair the preview

1. **Mac.** Open the `dist/AutoSidecar-Companion.pkg` you built and follow the Installer prompts. It includes `/Applications/AutoSidecar Companion.app` and a Core Audio component. If the app does not appear in the menu bar, open it from Applications and start setup.
2. **iPad.** Open [WiredDisplayClient.xcodeproj](iPadOSClient/WiredDisplayClient/WiredDisplayClient.xcodeproj) in Xcode and select the `WiredDisplayClient` scheme. In **Signing & Capabilities**, select your development team and a bundle identifier available to that team. Connect and unlock your iPad, then trust the Mac if prompted. Select the iPad as the run destination and click **Run**. Enable Developer Mode if iPadOS prompts you. [Running on a device](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices) · [Developer Mode](https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device) · [Trust This Computer](https://support.apple.com/en-us/109054)
3. **First pairing.** Sign in to macOS and keep the iPad receiver in the foreground. Confirm the pairing on both devices once you have checked that their codes match.
4. **Permissions.** In **System Settings → Privacy & Security** on the Mac, allow screen recording. To hear Mac audio on the iPad, grant microphone access to the Mac app so it can read the virtual audio device. To test iPad input, enable input in the Mac app and grant Accessibility access. Reopen the app if macOS asks. The iPad microphone starts disabled. [Screen recording access](https://support.apple.com/guide/mac-help/mchld6aa7d23/mac) · [Microphone access](https://support.apple.com/guide/mac-help/mchla1b1e1fe/mac)
5. **Daily use.** While signed in to macOS, open the iPad receiver and plug in the cable. Paired devices will try to reconnect. Turn on **Mac audio on this iPad** in the receiver and adjust the **iPad Speaker** volume in the Mac’s Sound settings. Pairing and streaming start after a macOS user signs in.

## Free signing and USB renewal

The iPad receiver's provisioning profile lasts **seven days** when installed with Xcode's free Personal Team. Finish the first installation and pairing in Xcode, then connect and unlock the iPad and open `續簽 iPad 接收器.command` in the repository on the Mac to check or renew manually. [Apple developer accounts](https://developer.apple.com/help/account/basics/about-your-developer-account)

To have the Mac check automatically on each USB connection, run this once:

```sh
/usr/bin/python3 scripts/renew-receiver.py --enable-auto --launch-url autosidecar-companion://usb
```

Keep the source folder in place and stay signed in to Xcode. After Mac login, the agent waits for a fresh USB connection and an unlocked iPad. It asks Xcode for a signed build when less than 24 hours remain or when it has no expiry on record. It updates the existing app using the same team and bundle identifier to preserve app data and pairing. If Apple returns the same expiry, the current app stays installed and the next USB connection checks again. Run `/usr/bin/python3 scripts/renew-receiver.py --disable-auto` to turn off automatic renewal.

## Display, audio, and connection

- The host negotiates resolution, scale, and refresh rate based on the iPad’s built-in display. It waits for the receiver to report display information and negotiates up to 120 FPS. The reported display limit, Low Power Mode, or the optional 60 Hz compatibility setting can lower the ceiling. If high refresh or HDR fails to start, the host retries in stages and can fall back to 60 Hz SDR at the same resolution.
- USB is the default. Audio uses 48 kHz stereo PCM. The iPad’s selected output determines the playback sample rate and channel count. On disconnect, Companion attempts to release the virtual display and restore any Mac audio output it changed.
- **Wi-Fi is experimental.** Pair over USB and put both devices on the same local network. Enable Wi-Fi in the iPad receiver and grant Local Network access if prompted. Quit the USB host on the Mac and start the LAN host with `open -a "AutoSidecar Companion" --args --lan-interface en0`. Replace `en0` with the interface connected to that network. The iPad can discover the host through Bonjour or use the network address remembered from a USB session, then verify the paired key. Automatic reconnection without USB, input, and sustained audio still need testing on physical devices.

## Mac interface preview

<p align="center">
  <img src="docs/images/mac-display-panel.webp" width="302" alt="Mac display panel with Retina workspace, quality, and refresh rate settings">
  <img src="docs/images/mac-audio-panel.webp" width="302" alt="Mac audio panel with iPad Speaker and headphone switching settings">
</p>

*Display and audio settings in the Mac menu bar, rendered by the app with sample data.*

## Verification

```sh
swift test
python3 CompanionTests/check_mac.py dist/AutoSidecar-Companion.pkg
bash build-receiver.sh dist
python3 CompanionTests/check_receiver.py dist/AutoSidecar-iPad-unsigned.ipa
python3 CompanionTests/check_audio_routes.py .
mkdir -p dist
xcrun swiftc -swift-version 6 macOSHost/Host/MacBookLayout.swift CompanionTests/layout-tests.swift -o dist/layout-tests
./dist/layout-tests
```

**Verified for 0.2.1:** 195 Swift unit tests, the universal Mac preview package, and an iPadOS device build and packaging checks. The Mac package is not notarized and the iPad test build is unsigned.

**Still to test on physical devices:** USB pairing across iPad models, MacBook input and iPad audio playback, headless Mac mini cold starts, and XREAL handover on disconnect. The negotiated 120 FPS ceiling and receiver counts are software metrics. Measuring the panel refresh rate, HDR brightness, and audio latency requires hardware tests. Metal presentation callbacks are available on physical iPads. The Mac virtual display uses the private `CGVirtualDisplay` API at runtime, and compatibility may vary across macOS versions.

## Signing and license

Maintainers sign in to Xcode using an Apple Developer Program team and set `RECEIVER_TEAM_ID`. This command archives the receiver and exports a signed IPA for App Store Connect.

```sh
bash build-receiver.sh --release dist
```

Upload `dist/AutoSidecar-iPad-AppStoreConnect.ipa` to App Store Connect for review and distribution. Once the receiver has a public installation URL, build the Mac release package with the command below. It signs the app and installer, submits the package for Apple notarization, staples the ticket, and verifies the installer.

```sh
python3 build-mac.py --release dist/AutoSidecar-Companion.pkg
```

Set `APP_SIGN_IDENTITY` (Developer ID Application), `INSTALLER_SIGN_IDENTITY` (Developer ID Installer), `NOTARY_PROFILE` (a notarization profile stored in Keychain), and `AUTOSIDECAR_RECEIVER_URL` (an App Store product page or public TestFlight invitation). Mac setup uses that URL for the download QR code. Public iPad distribution requires signing, review, and checking the channel’s license terms. [Mac notarization](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution) · [TestFlight](https://developer.apple.com/testflight/)

AutoSidecar Companion 0.2.0 is a modified version of sibawono’s WiredDisplay, dated November 25, 2026. The Mac host, iPad receiver, protocol, and audio implementation come from [upstream commit 64180c7](https://github.com/sibawono/WiredDisplay/tree/64180c7b9bed550bdd622e6c42c9d2e0773fc5ec). It is distributed under the [GNU General Public License, version 3](LICENSE). See the [changelog](docs/CHANGELOG.md) for Companion changes and use [`scripts/make-icons.sh`](scripts/make-icons.sh) to regenerate the Companion icons.
