#pragma once

// Reads live entities from the game (BattleManager lists) and fills
// Feat().entities for the ESP renderer. Call once per frame (main thread).
void EspUpdate();

// Human-readable resolver/ESP status for the menu debug line.
const char* EspDebugInfo();
