#pragma once
#include <cstdint>

// All game offsets / patterns live here. When the game updates, only this
// file needs editing. Prefer patterns (signature scans) over static offsets.
struct GameOffsets {
    // Pattern strings use "AA BB ?? CC" hex format, ?? = wildcard.
    // Fill these from your own RE work (Il2CppDumper + IDA) per game version.
    const char* playerUpdatePattern = nullptr;   // e.g. "F0 4F BD A9 ?? ?? ?? ??"
    uint64_t    playerUpdateOffset  = 0;         // adjust after match

    bool           enabledEsp     = false;
    bool           enabledAimbot  = false;
    bool           showFpsCounter = true;
    float          fovCamera      = 5.0f;        // matches old menu default
    float          uiScale        = 1.0f;
};

inline GameOffsets& Offsets() {
    static GameOffsets g;
    return g;
}
