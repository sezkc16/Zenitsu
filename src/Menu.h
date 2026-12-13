#pragma once
#include <CoreGraphics/CGGeometry.h>

// Draws the whole menu (called every frame from Overlay).
void MenuDraw();

// Last drawn menu rect, used for touch hit-testing.
CGRect MenuLastRect();

// Dark-purple theme setup (call once after ImGui context creation).
void MenuApplyStyle();
