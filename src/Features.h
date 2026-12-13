#pragma once
#include <vector>
#include <string>
#include "imgui.h"

// Entity snapshot filled by game hooks (Hooks.mm) once offsets are wired.
// ESP renderer consumes this each frame. Empty until Il2Cpp offsets land.
struct EntityInfo {
    ImVec2 screenPos;   // world-to-screen of entity origin (pixels)
    float  distM = 0;   // distance in meters
    float  health = 0;  // 0..100
    bool   alive = true;
    bool   isEnemy = true;
    int    kind = 0;    // 0 player, 1 monster/creep, 2 alert
    char   name[64] = {};
};

struct Features {
    // ESP toggles
    bool espEnabled = true;
    bool espPlayer  = true;
    bool espMonster = false;
    bool espAlert   = false;
    bool espLine    = false;
    bool espBox     = true;
    bool espHealth  = true;
    bool espDistance= true;
    bool espName    = true;
    bool espSkills  = false;
    bool minimapBounds = true;
    bool minimapCreep  = false;
    bool minimapRespawn= false;
    bool minimapRecall = false;
    float minimapIconSize = 24.0f;
    float minimapAlpha  = 1.0f;
    bool streamerMode   = false;
    bool threeFingerMenu= false;

    // Aimbot (Memory page)
    bool aimEnabled = false;
    int  aimPriority = 0; // 0 closest distance, 1 lowest HP

    // Misc
    bool showFpsCounter = true;

    std::vector<EntityInfo> entities; // filled by hooks
};

inline Features& Feat() {
    static Features f;
    return f;
}
