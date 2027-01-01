=========================================================
 KEYTECH 2.2.1 - portable build
 One keyboard, two Xbox 360 controllers
=========================================================

WHAT THIS IS
-----------
KEYTECH turns a single keyboard into two virtual Xbox 360
controllers, so two people can play local versus / co-op
games on one PC. Every key press still reaches your game.

Each player can be rebound inside the app, and F10 shows a
transparent overlay on top of your game.

SYSTEM REQUIREMENTS
-------------------
* Windows 10 or 11, 64-bit (x64).
* ViGEmBus driver - free, Microsoft-signed, installed once.
* No other dependencies. Nothing else to install.

IMPORTANT - OTHER PLATFORMS
---------------------------
This build is Windows-only. KEYTECH creates virtual
controllers through the ViGEmBus kernel driver and draws its
interface with Win32 / GDI+, so there is no macOS or Linux
build and it will not run under Wine. The source is in the
GitHub repository if you want to port it.

QUICK START (5 MINUTES)
-----------------------
1. Extract this whole folder somewhere you can write to
   (Desktop, Documents, or a USB stick). Do not run it from
   inside the ZIP file itself.

2. Install the ViGEmBus driver once:
   - Easiest: open KEYTECH and click "Open download page" on
     the banner, then run the ViGEmBus installer you
     downloaded and reboot if it asks.
   - Or get it directly from the official release page:
     https://github.com/nefarius/ViGEmBus/releases
   KEYTECH is not affiliated with ViGEmBus; it is the
   standard open-source virtual gamepad driver.

3. Double-click keytech.exe.

4. The sidebar should show "Controllers: Active" and
   "ViGEmBus: Online". If ViGEmBus says "Get driver", step 2
   did not finish - install it and press "Check again".

5. Press a key and watch the matching button light up.

WINDOWS WARNINGS (SMARTSCREEN / SMART APP CONTROL)
--------------------------------------------------
This build is not code-signed, so Windows may warn you:

* "Windows protected your PC" (SmartScreen): click
  "More info", then "Run anyway". This is expected for a
  small unsigned open-source app.

* Smart App Control (Windows 11, Security > App & browser
  control): it may block the file with "An Application
  Control policy has blocked this file" and offers no
  override button. We will not ask you to weaken a security
  setting to run a game utility. Prefer either:
  - allow the file in Windows Security if Windows offers it,
  - or build from source (see below): a locally compiled
    copy carries no internet download mark, which is what
    Smart App Control objects to.

CONTROLS
--------
F9   Pause / resume controller output
F10  Show / hide the in-game overlay

Default bindings (all of them can be changed in-app):
                     Player 1        Player 2
  Up / Down      W / S           Up / Down arrow
  Left / Right   A / D           Left / Right arrow
  A / B / X / Y  J / K / U / I   Numpad 1 / 2 / 4 / 5
  LB / RB        O / L           Numpad 6 / 3
  Back / Start   R / E           Numpad . / Numpad 0

LT, RT, L3 and R3 start unbound. Click a binding, press the
new key, or press Delete to clear it. Esc cancels. Changes
save straight away.

WHAT IS IN THIS ZIP
-------------------
  keytech.exe   the app (portable, no installer)
  config.json   your key bindings and overlay settings
  icon.ico      window / shortcut icon
  README.txt    this file
  LICENSE       MIT license

Keep config.json next to keytech.exe. Delete it to reset
every setting back to the defaults. When KEYTECH is installed
with the MSI to Program Files, settings live in
%APPDATA%\KEYTECH\config.json instead.

TROUBLESHOOTING
---------------
* "ViGEmBus: Get driver" - the driver is missing or the
  machine has not rebooted since installing it. Install from
  the official page, reboot, then press "Check again".
* Game does not see a controller - start KEYTECH before the
  game, and use borderless windowed mode for the overlay.
* Keys do nothing in a game - some games ignore synthetic
  input in exclusive fullscreen; run windowed / borderless.
* Antivirus blocks the exe - the binary is unsigned; add the
  folder to your antivirus exclusions or build from source.

UNINSTALL
---------
Delete this folder. Then, if you want the driver gone too,
uninstall "ViGEm Bus Driver" from Windows Settings > Apps.
KEYTECH writes nothing to the registry and no files outside
this folder.

PRIVACY
-------
No accounts, no telemetry, no background service. The app
opens a browser page only when you click the driver link.

BUILD FROM SOURCE
-----------------
Sources: https://github.com/MangoOnTop/keytech
Requires MinGW-w64 (MSYS2) with g++ on PATH.
  git clone https://github.com/MangoOnTop/keytech
  cd keytech
  build.bat
The build writes build\keytech.exe. Optional packages:
  powershell -File package.ps1     -> dist\keytech-portable.zip
  powershell -File build-msi.ps1   -> dist\keytech-setup.msi (needs WiX v3)

LICENSE
-------
MIT License. See LICENSE.
