# KEYTECH

Turns one keyboard into two Xbox 360 controllers, so two people can play local versus games on the same PC. Needs the [ViGEmBus](https://github.com/nefarius/ViGEmBus/releases/latest) driver.

## Download

- [keytech-setup.msi](https://github.com/MangoOnTop/keytech/releases/latest/download/keytech-setup.msi) — version 2.2.1. Installs the app with Start Menu and Desktop shortcuts. Install the ViGEmBus driver first.

The v2.2.1 release ships only the MSI. The portable ZIP was removed from that release. Newer releases build and publish both the MSI and `keytech-portable.zip`.

The MSI is unsigned, so SmartScreen asks for **More info → Run anyway**. If Smart App Control blocks it, build from source instead: install MSYS2 with `mingw-w64-x86_64-gcc`, download the source code, double-click `run.bat` (it builds the app, then starts it).

Windows 10/11 x64 only(for now).

Releases: run `release.ps1`. It bumps the version and pushes a tag. Then the GitHub Actions workflow builds the MSI and the portable ZIP and publishes both. The files stay unsigned until the repo has the `SIGNPATH_API_TOKEN` and `SIGNPATH_ORG_ID` secrets; see [docs/CODE_SIGNING.md](docs/CODE_SIGNING.md).

MIT licensed.
