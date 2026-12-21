@echo off
setlocal enabledelayedexpansion

if not exist build mkdir build

echo ========================================================
echo   KEYTECH // COMPILATION PIPELINE
echo ========================================================

echo [1/2] Compiling Windows Resources (App Icon + Manifest)...
windres resource.rc -O coff -o resource.o
if errorlevel 1 (
    echo Resource compilation failed!
    exit /b 1
)

echo [2/2] Compiling KEYTECH Engine (Realistic Gamepads + Pro UI)...
g++ -std=c++17 -O2 ^
    -I third_party/ViGEmClient/include ^
    -I third_party/json ^
    src/main.cpp ^
    src/mapping.cpp ^
    src/ui.cpp ^
    third_party/ViGEmClient/src/ViGEmClient.cpp ^
    resource.o ^
    -o build/keytech.exe ^
    -lgdiplus ^
    -lgdi32 ^
    -luser32 ^
    -ldwmapi ^
    -lcomctl32 ^
    -lwinmm ^
    -lsetupapi ^
    -lole32 ^
    -luuid ^
    -lurlmon ^
    -lshell32 ^
    -static-libgcc ^
    -static-libstdc++ ^
    -static ^
    -mwindows

if errorlevel 1 (
    echo Engine compilation failed!
    exit /b 1
)

echo.
echo [Verify] Copying config.json to build folder...
copy /Y config.json build\config.json >nul
copy /Y icon.ico build\icon.ico >nul

echo.
echo ========================================================
echo   BUILD COMPLETE!
echo   Engine:   build\keytech.exe
echo   Portable: powershell -ExecutionPolicy Bypass -File package.ps1
echo   MSI:      powershell -ExecutionPolicy Bypass -File build-msi.ps1 ^(needs WiX v3^)
echo ========================================================
