#import "Menu.h"
#include "imgui.h"
#include "Offsets.h"
#include "Features.h"
#include "GameEsp.h"
#include <cstring>

static CGRect g_lastRect = CGRectZero;
static int    g_page = 0;
static int    g_espTab = 0;
static int    g_memTab = 0;
static char   g_licenseKey[128] = {};
static char   g_spoofName[64] = {};
static char   g_spoofId[64] = {};

CGRect MenuLastRect() { return g_lastRect; }

void MenuApplyStyle() {
    ImGuiStyle& s = ImGui::GetStyle();
    ImVec4 bg      = ImVec4(0.09f, 0.04f, 0.20f, 0.94f);
    ImVec4 panel   = ImVec4(0.16f, 0.09f, 0.31f, 1.00f);
    ImVec4 accent  = ImVec4(0.49f, 0.30f, 1.00f, 1.00f);
    ImVec4 accent2 = ImVec4(0.65f, 0.30f, 1.00f, 1.00f);
    ImVec4 text    = ImVec4(0.95f, 0.94f, 0.99f, 1.00f);
    ImVec4 textDim = ImVec4(0.65f, 0.60f, 0.78f, 1.00f);
    ImVec4* c = s.Colors;
    c[ImGuiCol_WindowBg]        = bg;
    c[ImGuiCol_ChildBg]         = panel;
    c[ImGuiCol_PopupBg]         = panel;
    c[ImGuiCol_Border]          = ImVec4(0.30f, 0.18f, 0.55f, 0.60f);
    c[ImGuiCol_FrameBg]         = ImVec4(0.20f, 0.12f, 0.38f, 1.00f);
    c[ImGuiCol_FrameBgHovered]  = ImVec4(0.26f, 0.16f, 0.47f, 1.00f);
    c[ImGuiCol_FrameBgActive]   = accent;
    c[ImGuiCol_TitleBg]         = bg;
    c[ImGuiCol_TitleBgActive]   = bg;
    c[ImGuiCol_MenuBarBg]       = panel;
    c[ImGuiCol_ScrollbarBg]     = panel;
    c[ImGuiCol_ScrollbarGrab]   = accent;
    c[ImGuiCol_ScrollbarGrabHovered] = accent2;
    c[ImGuiCol_ScrollbarGrabActive]  = accent2;
    c[ImGuiCol_CheckMark]       = ImVec4(0.93f, 0.91f, 1.00f, 1.00f);
    c[ImGuiCol_SliderGrab]      = accent;
    c[ImGuiCol_SliderGrabActive] = accent2;
    c[ImGuiCol_Button]          = accent;
    c[ImGuiCol_ButtonHovered]   = accent2;
    c[ImGuiCol_ButtonActive]    = accent2;
    c[ImGuiCol_Header]          = panel;
    c[ImGuiCol_HeaderHovered]   = ImVec4(0.24f, 0.15f, 0.42f, 1.00f);
    c[ImGuiCol_HeaderActive]    = accent;
    c[ImGuiCol_Separator]       = ImVec4(0.30f, 0.18f, 0.55f, 0.60f);
    c[ImGuiCol_ResizeGrip]      = ImVec4(0.30f, 0.18f, 0.55f, 0.40f);
    c[ImGuiCol_Tab]             = panel;
    c[ImGuiCol_TabHovered]      = ImVec4(0.24f, 0.15f, 0.42f, 1.00f);
    c[ImGuiCol_Text]            = text;
    c[ImGuiCol_TextDisabled]    = textDim;
    s.WindowRounding = 10.0f;
    s.ChildRounding  = 8.0f;
    s.FrameRounding  = 6.0f;
    s.GrabRounding   = 6.0f;
    s.TabRounding    = 6.0f;
    s.WindowBorderSize = 1.0f;
}

// ---- Tiffany-style widgets ----

// Off/On segmented pill toggle (selected side = accent)
static void TogglePill(const char* label, bool* v) {
    ImGui::Text("%s", label);
    ImGui::SameLine(ImGui::GetContentRegionAvail().x - 110.0f);
    ImGui::PushStyleVar(ImGuiStyleVar_FrameRounding, 6.0f);
    if (!*v) ImGui::PushStyleColor(ImGuiCol_Button, ImVec4(0.49f, 0.30f, 1.00f, 1.0f));
    else     ImGui::PushStyleColor(ImGuiCol_Button, ImVec4(0.20f, 0.12f, 0.38f, 1.0f));
    if (ImGui::Button("Off", ImVec2(52, 24))) *v = false;
    ImGui::PopStyleColor();
    ImGui::SameLine();
    if (*v) ImGui::PushStyleColor(ImGuiCol_Button, ImVec4(0.49f, 0.30f, 1.00f, 1.0f));
    else     ImGui::PushStyleColor(ImGuiCol_Button, ImVec4(0.20f, 0.12f, 0.38f, 1.0f));
    if (ImGui::Button("On", ImVec2(52, 24))) *v = true;
    ImGui::PopStyleColor();
    ImGui::PopStyleVar();
}

// Diamond checkbox (Tiffany style)
static void DiamondCheckbox(const char* label, bool* v) {
    ImVec2 pos = ImGui::GetCursorScreenPos();
    ImGui::InvisibleButton(label, ImVec2(20, 20));
    bool clicked = ImGui::IsItemClicked();
    if (clicked) *v = !*v;
    ImDrawList* dl = ImGui::GetWindowDrawList();
    ImVec2 c(pos.x + 10, pos.y + 10);
    ImVec2 pts[4] = {{c.x, c.y - 8}, {c.x + 8, c.y}, {c.x, c.y + 8}, {c.x - 8, c.y}};
    if (*v) {
        dl->AddQuadFilled(pts[0], pts[1], pts[2], pts[3], IM_COL32(150, 110, 255, 255));
    } else {
        dl->AddQuad(pts[0], pts[1], pts[2], pts[3], IM_COL32(150, 145, 190, 220), 1.4f);
    }
    ImGui::SameLine();
    ImGui::Text("%s", label);
}

// Slider row: label left, value right, [ - slider + ] like Tiffany
static void SliderRow(const char* label, float* v, float lo, float hi, const char* fmt, float step) {
    ImGui::Text("%s", label);
    char valbuf[32];
    snprintf(valbuf, sizeof(valbuf), fmt, *v);
    float valW = ImGui::CalcTextSize(valbuf).x;
    ImGui::SameLine(ImGui::GetContentRegionAvail().x - valW);
    ImGui::Text("%s", valbuf);

    float avail = ImGui::GetContentRegionAvail().x;
    if (ImGui::Button("-", ImVec2(26, 24))) {
        *v -= step;
        if (*v < lo) *v = lo;
    }
    ImGui::SameLine();
    ImGui::SetNextItemWidth(avail - 64.0f);
    ImGui::SliderFloat("##slider", v, lo, hi, "");
    ImGui::SameLine();
    if (ImGui::Button("+", ImVec2(26, 24))) {
        *v += step;
        if (*v > hi) *v = hi;
    }
}

static void SectionHeader(const char* title, const char* desc) {
    ImGui::PushStyleColor(ImGuiCol_ChildBg, ImVec4(0.13f, 0.07f, 0.26f, 1.0f));
    ImGui::BeginChild("##sectionHeader", ImVec2(0, 54), ImGuiChildFlags_Borders);
    ImGui::Text("%s", title);
    ImGui::TextDisabled("%s", desc);
    ImGui::EndChild();
    ImGui::PopStyleColor();
    ImGui::Spacing();
}

static void SubTabs(const char* const* names, int count, int* sel) {
    for (int i = 0; i < count; i++) {
        if (i) ImGui::SameLine();
        bool active = (*sel == i);
        if (active) ImGui::PushStyleColor(ImGuiCol_Button, ImVec4(0.49f, 0.30f, 1.00f, 1.0f));
        else        ImGui::PushStyleColor(ImGuiCol_Button, ImVec4(0.20f, 0.12f, 0.38f, 1.0f));
        if (ImGui::Button(names[i])) *sel = i;
        ImGui::PopStyleColor();
    }
    ImGui::Separator();
}

static void DrawEspPage() {
    Features& f = Feat();
    SectionHeader("[ESP]", "Player, monster & alert overlays.");
    SliderRow("Fov Camera", &Offsets().fovCamera, 1.0f, 10.0f, "%.0f", 1.0f);
    SliderRow("Scale UI", &Offsets().uiScale, 0.7f, 1.6f, "%.2fx", 0.02f);
    const char* tabs[] = {"Player", "Monster", "Alert"};
    SubTabs(tabs, 3, &g_espTab);
    ImGui::TextDisabled("%s", EspDebugInfo());
    if (g_espTab == 0) {
        TogglePill("Player ESP", &f.espEnabled);
        DiamondCheckbox("Line", &f.espLine);
        ImGui::SameLine(); DiamondCheckbox("Box", &f.espBox);
        DiamondCheckbox("Health", &f.espHealth);
        ImGui::SameLine(); DiamondCheckbox("Distance", &f.espDistance);
        DiamondCheckbox("Hero Name", &f.espName);
        ImGui::SameLine(); DiamondCheckbox("Skills Cooldown", &f.espSkills);
    } else if (g_espTab == 1) {
        TogglePill("Monster ESP", &f.espMonster);
        TogglePill("Show monster timer", &f.espMonster);
        TogglePill("Minions ESP", &f.espMonster);
    } else {
        TogglePill("Alert ESP", &f.espAlert);
    }
}

static void DrawMemoryPage() {
    Features& f = Feat();
    SectionHeader("[Memory]", "Aimbot, combos, retribution & auto swap.");
    const char* tabs[] = {"Aimbot", "Hero Combo", "Auto Retribution", "Auto Swap", "Aim Prediction"};
    SubTabs(tabs, 5, &g_memTab);
    if (g_memTab == 0) {
        TogglePill("Enable Aimbot", &f.aimEnabled);
        const char* prio[] = {"Closest Distance", "Lowest HP"};
        ImGui::Combo("Aim Priority", &f.aimPriority, prio, 2);
        ImGui::TextDisabled("Select your hero in a match to configure aim FABs.");
        ImGui::Text("Current Hero: %s", "—");
    } else if (g_memTab == 1) {
        TogglePill("Enable Hero Combo", &f.aimEnabled);
        ImGui::TextDisabled("Per-hero combo logic pending offsets.");
    } else if (g_memTab == 2) {
        TogglePill("Auto Retribution", &f.aimEnabled);
        ImGui::Text("Mode");
        const char* modes[] = {"Always", "Smart", "Low HP only"};
        static int mode = 0;
        ImGui::SetNextItemWidth(-1);
        ImGui::Combo("##retMode", &mode, modes, 3);
        ImGui::TextDisabled("Always: Ignore nearby enemies and cast Retribution");
        DiamondCheckbox("Lord", &f.aimEnabled);
        ImGui::SameLine(); DiamondCheckbox("Buff (Red/Orange)", &f.aimEnabled);
        DiamondCheckbox("Turtle", &f.aimEnabled);
        TogglePill("Auto Purify", &f.aimEnabled);
    } else if (g_memTab == 3) {
        TogglePill("Enable Auto Swap", &f.aimEnabled);
        DiamondCheckbox("Auto use Winter Crown", &f.aimEnabled);
        ImGui::TextDisabled("Buy Priority (top tried first) — pending offsets.");
    } else {
        TogglePill("Enable Aim Prediction", &f.aimEnabled);
        ImGui::TextDisabled("Pending offsets (projectile speed data).");
    }
}

static void DrawMinimapPage() {
    Features& f = Feat();
    SectionHeader("[Minimap]", "Custom minimap tracking & overlay.");
    TogglePill("Enabled", &f.espEnabled);
    DiamondCheckbox("Show minimap bounds", &f.minimapBounds);
    ImGui::Text("Jungle");
    DiamondCheckbox("Show buffs only", &f.minimapCreep);
    DiamondCheckbox("Show all creep", &f.minimapCreep);
    DiamondCheckbox("Show respawn time", &f.minimapRespawn);
    ImGui::Text("Recall");
    DiamondCheckbox("Show recall (enemies)", &f.minimapRecall);
    SliderRow("Icon size", &f.minimapIconSize, 8.0f, 48.0f, "%.0f", 1.0f);
    SliderRow("HP ring", &f.minimapAlpha, 0.1f, 1.0f, "%.2f", 0.05f);
}

static void DrawRoomPage() {
    Features& f = Feat();
    SectionHeader("[Room]", "Ally & enemy roster for this match.");
    const char* tabs[] = {"Allies (0)", "Enemies (0)", "Draft Advisor", "Battle Manager", "Counter Build"};
    SubTabs(tabs, 5, &g_memTab);
    // Roster table header like Tiffany
    ImGui::Text("Name        Status   WinRate   Rank   Star   Hero   Spell   Lane   Top 3");
    ImGui::Separator();
    ImGui::TextDisabled("Join a match.");
    TogglePill("Enable Room", &f.espEnabled);
}

static void DrawStreamPage() {
    Features& f = Feat();
    SectionHeader("[Stream]", "Stream live ESP data to another device.");
    ImGui::Text("Room: %s", "------");
    ImGui::TextDisabled("https://maps.example.com/?room=------");
    if (ImGui::Button("Copy Link")) {}
    ImGui::SameLine();
    if (ImGui::Button("Regenerate")) {}
    TogglePill("Start Stream", &f.streamerMode);
}

static void DrawAccountPage() {
    SectionHeader("[Account]", "Back up and restore game accounts.");
    ImGui::Text("License Key");
    ImGui::SetNextItemWidth(320);
    ImGui::InputTextWithHint("##license_key", "Paste or type your license key here",
                             g_licenseKey, sizeof(g_licenseKey));
    if (ImGui::Button("Apply")) {
        // TODO: call auth helper with g_licenseKey (see Hooks.mm notes)
    }
    ImGui::Separator();
    ImGui::Text("Current account");
    ImGui::TextDisabled("No account loaded yet — sign in to the game first.");
    if (ImGui::Button("Backup Now")) {}
    ImGui::SameLine();
    if (ImGui::Button("Reset Guest")) {}
    ImGui::Text("Saved accounts");
    ImGui::TextDisabled("No backups yet. Tap Backup Now while signed in to save this account.");
}

static void DrawSettingsPage() {
    SectionHeader("[Settings]", "License, language & app preferences.");
    Features& f = Feat();
    ImGui::Text("License");
    ImGui::TextDisabled("Not licensed");
    ImGui::SameLine(220);
    ImGui::Text("Language");
    const char* langs[] = {"EN", "RU", "TR", "ID", "KM"};
    static int lang = 0;
    for (int i = 0; i < 5; i++) {
        if (i) ImGui::SameLine();
        bool active = (lang == i);
        if (active) ImGui::PushStyleColor(ImGuiCol_Button, ImVec4(0.49f, 0.30f, 1.00f, 1.0f));
        else        ImGui::PushStyleColor(ImGuiCol_Button, ImVec4(0.20f, 0.12f, 0.38f, 1.0f));
        if (ImGui::Button(langs[i])) lang = i;
        ImGui::PopStyleColor();
    }
    TogglePill("Show FPS counter", &f.showFpsCounter);
    TogglePill("Streamer mode", &f.streamerMode);
    TogglePill("Three-finger menu", &f.threeFingerMenu);
    ImGui::Separator();
    ImGui::Text("Spoof Account");
    ImGui::InputTextWithHint("##spoofName", "Fake name", g_spoofName, sizeof(g_spoofName));
    ImGui::InputTextWithHint("##spoofId", "Fake ID / server", g_spoofId, sizeof(g_spoofId));
    ImGui::TextDisabled("Show a fake name, ID and server on your own screen. Nothing is sent to the server.");
    ImGui::Separator();
    ImGui::Text("Login via license key");
    ImGui::TextDisabled("Enter your license key to activate this menu.");
    ImGui::SetNextItemWidth(320);
    ImGui::InputTextWithHint("##license_key_settings", "Paste or type your license key here",
                             g_licenseKey, sizeof(g_licenseKey));
    if (ImGui::Button("Apply##settingsApply")) {
        // TODO: auth helper with g_licenseKey
    }
}

void MenuDraw() {
    ImGui::SetNextWindowSize(ImVec2(680, 440), ImGuiCond_FirstUseEver);
    ImGui::SetNextWindowPos(ImVec2(24, 24), ImGuiCond_FirstUseEver);
    ImGuiWindowFlags flags = ImGuiWindowFlags_NoTitleBar;
    if (!ImGui::Begin("Zenitsu", nullptr, flags)) {
        g_lastRect = CGRectZero;
        ImGui::End();
        return;
    }
    g_lastRect = CGRectMake(ImGui::GetWindowPos().x, ImGui::GetWindowPos().y,
                            ImGui::GetWindowSize().x, ImGui::GetWindowSize().y);

    // Manual drag by the custom title strip (NoTitleBar window)
    {
        static bool dragging = false;
        static ImVec2 dragOff(0, 0);
        ImVec2 mp = ImGui::GetIO().MousePos;
        ImVec2 wp = ImGui::GetWindowPos();
        float ww = ImGui::GetWindowSize().x;
        if (!dragging && ImGui::IsMouseClicked(0) &&
            mp.x >= wp.x && mp.x < wp.x + ww && mp.y >= wp.y && mp.y < wp.y + 30) {
            dragging = true;
            dragOff = ImVec2(mp.x - wp.x, mp.y - wp.y);
        }
        if (dragging) {
            if (!ImGui::IsMouseDown(0)) dragging = false;
            else ImGui::SetWindowPos(ImVec2(mp.x - dragOff.x, mp.y - dragOff.y));
        }
    }

    // Centered title + drag handle at top
    {
        const char* title = "Zenitsu";
        float tw = ImGui::CalcTextSize(title).x;
        float avail = ImGui::GetContentRegionAvail().x;
        ImGui::SetCursorPosX(ImGui::GetCursorPosX() + (avail - tw) * 0.5f);
        ImGui::Text("%s", title);
    }
    ImGui::Separator();

    const char* pages[] = {"ESP", "Memory", "Room", "Minimap", "Stream", "Account", "Settings"};
    ImGui::BeginChild("##sidebar", ImVec2(112, 0), ImGuiChildFlags_Borders);
    for (int i = 0; i < IM_ARRAYSIZE(pages); i++) {
        bool active = (g_page == i);
        if (active) ImGui::PushStyleColor(ImGuiCol_Button, ImVec4(0.49f, 0.30f, 1.00f, 1.0f));
        else        ImGui::PushStyleColor(ImGuiCol_Button, ImVec4(0.20f, 0.12f, 0.38f, 1.0f));
        if (ImGui::Button(pages[i], ImVec2(96, 36))) g_page = i;
        ImGui::PopStyleColor();
    }
    ImGui::EndChild();
    ImGui::SameLine();

    ImGui::BeginChild("##content", ImVec2(0, 0), ImGuiChildFlags_None);
    switch (g_page) {
        case 0: DrawEspPage(); break;
        case 1: DrawMemoryPage(); break;
        case 2: DrawRoomPage(); break;
        case 3: DrawMinimapPage(); break;
        case 4: DrawStreamPage(); break;
        case 5: DrawAccountPage(); break;
        case 6: DrawSettingsPage(); break;
        default: break;
    }
    ImGui::EndChild();
    ImGui::End();
}
