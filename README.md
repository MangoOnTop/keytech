# KEYTECH

KEYTECH maps keyboard input to two virtual Xbox 360 controllers via ViGEmBus, allowing two players to play local versus fighting games on a single keyboard.

## Installation

### Option A: Installer (Easiest)
Download and run **[KeytechSetup.exe](https://github.com/MangoOnTop/keytech/releases/latest/download/KeytechSetup.exe)** from Releases. It automatically installs the ViGEmBus driver if missing.
- Windows SmartScreen may show a warning: click **More info** then **Run anyway**.
- If Windows Smart App Control (SAC) is enabled, it blocks unsigned installers with no override. Use Option C instead.

### Option B: Portable ZIP (No Installer)
Download **[keytech-portable.zip](https://github.com/MangoOnTop/keytech/releases/latest/download/keytech-portable.zip)** from the latest release, extract the folder anywhere you can write to, and double-click `keytech.exe`. The ZIP holds the app, the default bindings, the icon, the license and a `README.txt` with the whole procedure for someone who has never seen the app.
- The ZIP is a release asset, not a file in the repository: build it with `package.ps1` and attach it to the release, so rebuilds don't pile up binaries in git history.
- The asset name stays `keytech-portable.zip` on every release, which is what makes the `releases/latest/download/...` link above work for all future versions.
- ViGEmBus is still required (the app links to the official download page).
- Windows 10/11 x64 only — there is no macOS or Linux build, and Wine cannot reach the ViGEmBus driver.
- Regenerate just the ZIP after a build with `powershell -ExecutionPolicy Bypass -File package.ps1`.
- To cut a release, run `powershell -ExecutionPolicy Bypass -File release.ps1`: it bumps the version in `resource.rc`, builds, packages, pushes the version commit and publishes the release with both assets. Add `-Version 2.2.0` for a chosen version or `-DryRun` to stop before publishing.

### Option C: Build from Source (Works with Smart App Control)
1. Install MSYS2 from https://www.msys2.org, install MinGW-w64 (`pacman -S mingw-w64-x86_64-gcc`), and add `C:\msys64\mingw64\bin` to your system PATH.
2. Click **Code > Download ZIP** on GitHub and extract the folder.
3. Double-click `run.bat`. The first run builds the app; subsequent runs launch it directly. If ViGEmBus is missing, KEYTECH will offer to install it.

*Why Option C works:* a locally built executable carries no internet download mark, which is what Smart App Control objects to. We will not suggest turning a security setting off to run a game utility.

## Controls & Hotkeys

- **F9**: Pause / Resume controller input
- **F10**: Toggle in-game transparent overlay HUD

### Default Key Bindings
| Action | Player 1 | Player 2 |
|---|:---:|:---:|
| Up / Down / Left / Right | W / S / A / D | Up / Down / Left / Right Arrow |
| A / B / X / Y | J / K / U / I | Numpad 1 / 2 / 4 / 5 |
| LB / RB | O / L | Numpad 6 / 3 |
| Back / Start | R / E | Numpad . / Numpad 0 |

All keys can be rebound inside the app under the Key Mapper tab.

## Uninstallation
- **Option A**: Windows Settings > Apps > Installed apps > KEYTECH > Uninstall.
- **Option B**: Delete the extracted folder.
- The ViGEmBus driver can be uninstalled separately via Windows Settings > Apps.

## License
MIT License. See [LICENSE](LICENSE) for details.
