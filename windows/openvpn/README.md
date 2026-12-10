# OpenVPN binaries for the Windows build (not in the repo yet)
#
# The Windows app runs the bundled OpenVPN binary — the user must
# not have to install OpenVPN separately. Before building the
# Windows installer on a Windows machine:
#
# 1. Install OpenVPN for Windows once (https://openvpn.net).
# 2. Copy the whole `bin` folder from the install
#    (`C:\Program Files\OpenVPN\bin` — openvpn.exe, wintun.dll and
#    the .dll files next to them) into this folder, so it looks like:
#
#      windows/openvpn/bin/openvpn.exe
#      windows/openvpn/bin/wintun.dll
#      windows/openvpn/bin/...
#
# 3. Build: `flutter build windows --release`. The installer then
#    ships the app with `openvpn/` next to the exe, and the app
#    finds it there. The first connect needs admin rights once, so
#    OpenVPN can install the wintun driver — after that it just
#    works.
#
# This file is only a note: the binaries themselves are not
# committed to the repo.
