# Jailbreak touch backend

## Why this path exists

The CoreDevice UniversalHID path used by current iPhoneMirror releases requires Developer Mode and a matching Developer Disk Image. That path is not available on the iPhone 7 running iOS 15.7.9.

For USB-connected jailbroken devices, iPhoneMirror now has an alternate SpringBoard touch endpoint. The endpoint uses the MIT-licensed TouchSimulator-iOS16 HID event implementation and is packaged as a rootless ElleKit tweak. The Windows-side bridge detects iOS versions earlier than 17.4 and tries this endpoint over the already trusted USBMux connection instead of starting CoreDevice/DDI setup.

## Device setup (one-time)

1. Confirm Dopamine is active and ElleKit tweak injection is enabled.
2. Build/download the rootless \`iPhoneMirror Jailbreak Touch\` Debian package from the \`jailbreak-touch\` GitHub Actions workflow.
3. Install the package once with Sileo/Zebra (or dpkg), then respring.
4. Connect the iPhone over USB, unlock it, and trust the computer.
5. In iPhoneMirror, choose wired reverse control as usual. The phone-side endpoint starts inside SpringBoard; there is no app to launch manually.

The tweak listens only on device loopback port 17891. Host access is carried over usbmux; the tweak does not bind a LAN interface.

## Current limitations

- This first backend supports one active touch pointer. It does not provide multi-touch, keyboard HID, Home/volume buttons, or clipboard synchronization.
- It requires a rootless Dopamine/ElleKit environment. It does not bypass Apple's trust prompt or the need to trust the computer over USB.
- The upstream touch event synthesis has published iOS 14–16 rootless support, but this exact iPhone 7 / iOS 15.7.9 combination still requires on-device validation. Do not treat a successful package build as proof of working touch injection.
- iOS 17.4 and later continue using the existing CoreDevice/DDI route.

## Build

See [tools/jailbreak-touch/README.md](../tools/jailbreak-touch/README.md). The workflow builds the rootless \`.deb\` on macOS and publishes it as an Actions artifact.

## Protocol and safety

The host sends newline-delimited JSON commands through USBMux. Every touch command is acknowledged. If the host disconnects, the tweak releases the active contact and resets the digitizer state. The server validates normalized coordinates and accepts only one contact at a time.
