# iPhoneMirror jailbreak touch backend

A SpringBoard tweak exposes a local TCP endpoint. The Windows bridge connects to it through Apple USBMux; no Developer Mode, DDI, Wi-Fi, or manually launched phone-side app is needed after the tweak is installed and loaded.

## Target and current limits

- Rootless Dopamine / ElleKit, iOS 15.0+, arm64 (including iPhone 7).
- One active touch pointer only. Keyboard and multi-touch are not supported by this first backend.
- The listener binds to device loopback port 17891, not the LAN.

## Build and install

Install Theos and an iOS SDK, set \`THEOS\`, then run \`./build.sh\`. Install the resulting rootless \`.deb\` once with Sileo/Zebra or dpkg and respring.

## Protocol

Newline-delimited JSON: \`{"kind":"hello"}\`, \`{"kind":"touch","action":"down|move|up","x":0.0,"y":0.0}\`, and \`{"kind":"reset"}\`. Coordinates are normalized to screen bounds. Disconnect releases an active contact.

## Attribution

\`TouchSimulator.xm\`, \`TouchSimulator.h\`, and \`headers/\` are based on TouchSimulator-iOS16 by ignuslabs / Ryu, under MIT. See \`LICENSE\`.
