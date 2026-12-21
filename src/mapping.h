#pragma once
#include <vector>
#include <string>
#include <windows.h>
#include <ViGEm/Client.h>

// Analog triggers have no bit in XUSB_REPORT::wButtons, so they get ids above
// the 16-bit range. They are stored in config.json as "LT" and "RT".
const DWORD KEYTECH_BUTTON_LT = 0x10000;
const DWORD KEYTECH_BUTTON_RT = 0x20000;

struct Mapping {
    int key;      // Virtual-key code (VK_*); 0 = unbound
    DWORD button; // XUSB_GAMEPAD_* bit, or KEYTECH_BUTTON_LT / KEYTECH_BUTTON_RT
    int player;   // 0 = Player 1, 1 = Player 2
};

struct ButtonMeta {
    DWORD button;
    const char* id;
    const char* label;
};

extern std::vector<Mapping> mappings;
extern const std::vector<ButtonMeta> g_availableButtons;

// Overlay opacity (100-255), stored next to the bindings so it survives restarts
extern int g_overlayOpacity;

// Helper functions
std::string getKeyName(int vkCode);
bool isMapped(DWORD vk);
std::vector<int> getDuplicateKeys();
bool hasDuplicates();
int getKeyForButton(int player, DWORD button);
void setMapping(int player, DWORD button, int newKey);
void resetToDefaults();
bool isButtonPressed(const XUSB_REPORT& report, DWORD button);

// config.json lives next to the exe when that folder is writable (portable ZIP,
// dev build) and in %APPDATA%\KEYTECH when the app is installed under Program Files.
std::string getConfigPath();
bool loadConfig(const std::string& path);
bool saveConfig(const std::string& path);
bool loadUserConfig();
bool saveUserConfig();
