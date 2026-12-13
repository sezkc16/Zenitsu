#import "Esp.h"
#include "Features.h"
#include <cmath>
#include <cstdio>

void EspDraw() {
    Features& f = Feat();
    if (!f.espEnabled) return;
    ImDrawList* dl = ImGui::GetBackgroundDrawList();
    ImVec2 display = ImGui::GetIO().DisplaySize;
    ImVec2 bottomCenter(display.x * 0.5f, display.y);

    const ImU32 colBox    = IM_COL32(150, 110, 255, 230); // purple
    const ImU32 colEnemy  = IM_COL32(255, 220, 90, 230);  // gold (enemy)
    const ImU32 colText   = IM_COL32(255, 255, 255, 255);
    const ImU32 colEnemyT = IM_COL32(255, 210, 80, 255);

    for (const EntityInfo& e : f.entities) {
        if (!e.alive) continue;
        if (e.kind == 0 && !e.isEnemy) continue;
        if (e.kind == 1 && !f.espMonster) continue;
        if (e.kind == 2 && !f.espAlert) continue;
        if (e.screenPos.x < -100 || e.screenPos.y < -100 ||
            e.screenPos.x > display.x + 100 || e.screenPos.y > display.y + 100) continue;

        // Box size shrinks with distance (rough perspective).
        float h = 2200.0f / (e.distM + 30.0f);
        if (h < 14.0f) h = 14.0f;
        if (h > 320.0f) h = 320.0f;
        float w = h * 0.45f;
        ImVec2 tl(e.screenPos.x - w * 0.5f, e.screenPos.y - h);
        ImVec2 br(e.screenPos.x + w * 0.5f, e.screenPos.y);

        if (f.espBox) {
            dl->AddRect(tl, br, colBox, 3.0f, 0, 1.5f);
        }
        if (f.espLine) {
            dl->AddLine(bottomCenter, ImVec2(e.screenPos.x, br.y), colBox, 1.2f);
        }
        if (f.espHealth) {
            float hp = e.health;
            if (hp < 0) hp = 0;
            if (hp > 100) hp = 100;
            ImVec2 htl(tl.x - 6.0f, tl.y);
            ImVec2 hbr(tl.x - 2.0f, br.y);
            dl->AddRectFilled(htl, hbr, IM_COL32(20, 20, 30, 200));
            float fillH = (hbr.y - htl.y) * (hp / 100.0f);
            ImU32 hpCol = hp > 50 ? IM_COL32(60, 220, 90, 240)
                                  : (hp > 25 ? IM_COL32(250, 200, 60, 240)
                                             : IM_COL32(240, 70, 60, 240));
            dl->AddRectFilled(ImVec2(htl.x, hbr.y - fillH), hbr, hpCol);
        }

        char buf[96] = {};
        if (f.espName && e.name[0]) {
            snprintf(buf, sizeof(buf), "%s", e.name);
            ImVec2 ts = ImGui::CalcTextSize(buf);
            dl->AddText(ImVec2(e.screenPos.x - ts.x * 0.5f, tl.y - ts.y - 4), colEnemyT, buf);
        }
        if (f.espDistance) {
            snprintf(buf, sizeof(buf), "[%.0fm]", e.distM);
            ImVec2 ts = ImGui::CalcTextSize(buf);
            dl->AddText(ImVec2(e.screenPos.x - ts.x * 0.5f, br.y + 2), colText, buf);
        }
    }
}
