# VPN

Free VPN client for Android and Windows. Browse free servers by
country, check speed and ping, and pick a server to connect to.

## Features

- Live server list (free, no account or key needed), including
  servers in the US, Canada, UK, Germany and France
- Connect on Android with OpenVPN — first connect asks for the
  VPN permission
- Connect on Windows with the bundled OpenVPN binary — no separate
  OpenVPN install needed (first connect needs admin once, to
  install the wintun driver)
- Connection status, timer and live download/upload speeds
- Search by country, hostname or IP
- Sort by fastest speed or lowest ping
- Favorite servers, saved on your device
- Server details: IP, ping, speed, sessions, uptime
- Kill switch: Android system setting to block internet if the
  VPN drops (open it from the drawer)
- UDP/TCP protocol choice and auto-connect setting

## Getting Started

You need Flutter installed. Then:

```
flutter pub get
flutter run
```

Connect works on Android phones and on Windows. The web build
shows the server list only.

To build the Windows app, build on a Windows machine and copy the
OpenVPN `bin` folder into `windows/openvpn/` first — see
`windows/openvpn/README.md`.
