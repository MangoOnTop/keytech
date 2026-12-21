# KEYTECH

Turns one keyboard into two Xbox 360 controllers, so two people can play local versus games on the same PC. Needs the [ViGEmBus](https://github.com/nefarius/ViGEmBus/releases/latest) driver.

## Download

- [keytech-setup.msi](https://github.com/MangoOnTop/keytech/releases/latest/download/keytech-setup.msi) — installs the app with Start Menu and Desktop shortcuts. Install the ViGEmBus driver first.
- [keytech-portable.zip](https://github.com/MangoOnTop/keytech/releases/latest/download/keytech-portable.zip) — extract and run `keytech.exe`.

Both are unsigned, so SmartScreen asks for **More info → Run anyway**. If Smart App Control blocks them, build from source instead: install MSYS2 with `mingw-w64-x86_64-gcc`, download the ZIP, double-click `run.bat`.

Windows 10/11 x64 only(for now).

Releases: run `release.ps1`. It bumps the version and pushes a tag; the GitHub Actions workflow builds, signs and publishes both files.

MIT licensed.
