# KEYTECH

Turns one keyboard into two Xbox 360 controllers, so two people can play local versus games on the same PC. Needs the [ViGEmBus](https://github.com/nefarius/ViGEmBus/releases/latest) driver.

## Download

- [KeytechSetup.exe](https://github.com/MangoOnTop/keytech/releases/latest/download/KeytechSetup.exe) — installs the app and the driver if it's missing.
- [keytech-portable.zip](https://github.com/MangoOnTop/keytech/releases/latest/download/keytech-portable.zip) — extract and run `keytech.exe`.

Both are unsigned, so SmartScreen asks for **More info → Run anyway**. If Smart App Control blocks them, build from source instead: install MSYS2 with `mingw-w64-x86_64-gcc`, download the ZIP, double-click `run.bat`.

Windows 10/11 x64 only.

## Use

F9 pauses input, F10 shows the overlay. Default bindings: WASD/arrows to move, J K U I and numpad 1 2 4 5 for A B X Y. Rebind anything in the Key Mapper tab.

Releases: `release.ps1` bumps the version, builds, and publishes both files.

MIT licensed.
