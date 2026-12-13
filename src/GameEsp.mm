#import "GameEsp.h"
#include "Features.h"
#include "imgui.h"
#include <dlfcn.h>
#include <mach-o/dyld.h>
#include <cmath>
#include <cstring>
#include <cstdio>

// Minimal il2cpp API surface (resolved from UnityFramework at runtime).
struct Il2CppDomain;
struct Il2CppAssembly;
struct Il2CppImage;
struct Il2CppClass;
struct Il2CppObject;
struct Il2CppField;
struct Il2CppMethod;
struct Il2CppException;

typedef Il2CppDomain* (*il2cpp_domain_get_t)();
typedef const Il2CppAssembly** (*il2cpp_domain_get_assemblies_t)(Il2CppDomain*, size_t*);
typedef const Il2CppImage* (*il2cpp_assembly_get_image_t)(const Il2CppAssembly*);
typedef Il2CppClass* (*il2cpp_class_from_name_t)(const Il2CppImage*, const char*, const char*);
typedef Il2CppField* (*il2cpp_class_get_field_from_name_t)(Il2CppClass*, const char*);
typedef const Il2CppMethod* (*il2cpp_class_get_method_from_name_t)(Il2CppClass*, const char*, int);
typedef void (*il2cpp_field_get_value_t)(Il2CppObject*, Il2CppField*, void*);
typedef void (*il2cpp_field_static_get_value_t)(Il2CppField*, void*);
typedef Il2CppObject* (*il2cpp_runtime_invoke_t)(const Il2CppMethod*, Il2CppObject*, void**, Il2CppException**);
typedef void* (*il2cpp_object_unbox_t)(Il2CppObject*);
typedef const char* (*il2cpp_image_get_name_t)(const Il2CppImage*);

typedef struct { float x, y, z; } Vec3;

static il2cpp_domain_get_t p_domain_get = nullptr;
static il2cpp_domain_get_assemblies_t p_get_assemblies = nullptr;
static il2cpp_assembly_get_image_t p_assembly_get_image = nullptr;
static il2cpp_class_from_name_t p_class_from_name = nullptr;
static il2cpp_class_get_field_from_name_t p_get_field = nullptr;
static il2cpp_class_get_method_from_name_t p_get_method = nullptr;
static il2cpp_field_get_value_t p_field_get = nullptr;
static il2cpp_field_static_get_value_t p_field_static_get = nullptr;
static il2cpp_runtime_invoke_t p_invoke = nullptr;
static il2cpp_object_unbox_t p_unbox = nullptr;
static il2cpp_image_get_name_t p_img_name = nullptr;

static Il2CppField *f_bmInstance = nullptr, *f_localPlayer = nullptr;
static Il2CppField *f_showPlayers = nullptr, *f_showMonsters = nullptr;
static Il2CppField *f_hp = nullptr, *f_hpMax = nullptr, *f_pos = nullptr;
static Il2CppField *f_camp = nullptr, *f_bDeath = nullptr, *f_isPlayer = nullptr;
static Il2CppField *f_heroName = nullptr;
static const Il2CppMethod *m_camMain = nullptr, *m_w2s = nullptr;
static Il2CppClass *cls_camera = nullptr;

static char g_debug[256] = "esp: not started";
const char* EspDebugInfo() { return g_debug; }

static void SetDebug(const char* msg) {
    strncpy(g_debug, msg, sizeof(g_debug) - 1);
    g_debug[sizeof(g_debug) - 1] = 0;
}

static void* Sym(const char* name) {
    // Prefer the UnityFramework handle (two-level namespace safe),
    // fall back to flat RTLD_DEFAULT lookup.
    static void* handle = nullptr;
    if (!handle) {
        for (uint32_t i = 0; i < _dyld_image_count(); i++) {
            const char* path = _dyld_get_image_name(i);
            if (path && strstr(path, "UnityFramework")) {
                handle = dlopen(path, RTLD_NOW);
                break;
            }
        }
    }
    void* p = handle ? dlsym(handle, name) : nullptr;
    if (!p) p = dlsym(RTLD_DEFAULT, name);
    return p;
}

static const Il2CppImage* FindImage(const char* contains) {
    if (!p_domain_get || !p_get_assemblies || !p_assembly_get_image || !p_img_name) return nullptr;
    Il2CppDomain* domain = p_domain_get();
    if (!domain) return nullptr;
    size_t count = 0;
    const Il2CppAssembly** assemblies = p_get_assemblies(domain, &count);
    if (!assemblies) return nullptr;
    for (size_t i = 0; i < count; i++) {
        const Il2CppImage* img = p_assembly_get_image(assemblies[i]);
        if (!img) continue;
        const char* n = p_img_name(img);
        if (n && strstr(n, contains)) return img;
    }
    return nullptr;
}

static bool Resolve() {
    if (f_bmInstance) return true; // already fully resolved (retry-safe)
    p_domain_get = (il2cpp_domain_get_t)Sym("il2cpp_domain_get");
    p_get_assemblies = (il2cpp_domain_get_assemblies_t)Sym("il2cpp_domain_get_assemblies");
    p_assembly_get_image = (il2cpp_assembly_get_image_t)Sym("il2cpp_assembly_get_image");
    p_class_from_name = (il2cpp_class_from_name_t)Sym("il2cpp_class_from_name");
    p_get_field = (il2cpp_class_get_field_from_name_t)Sym("il2cpp_class_get_field_from_name");
    p_get_method = (il2cpp_class_get_method_from_name_t)Sym("il2cpp_class_get_method_from_name");
    p_field_get = (il2cpp_field_get_value_t)Sym("il2cpp_field_get_value");
    p_field_static_get = (il2cpp_field_static_get_value_t)Sym("il2cpp_field_static_get_value");
    p_invoke = (il2cpp_runtime_invoke_t)Sym("il2cpp_runtime_invoke");
    p_unbox = (il2cpp_object_unbox_t)Sym("il2cpp_object_unbox");
    p_img_name = (il2cpp_image_get_name_t)Sym("il2cpp_image_get_name");
    if (!p_domain_get || !p_get_assemblies || !p_assembly_get_image || !p_class_from_name ||
        !p_get_field || !p_get_method || !p_field_get || !p_field_static_get || !p_invoke || !p_unbox || !p_img_name) {
        SetDebug("esp: il2cpp symbols missing");
        return false;
    }

    const Il2CppImage* imgCS = FindImage("Assembly-CSharp");
    const Il2CppImage* imgCore = FindImage("UnityEngine.CoreModule");
    if (!imgCS) { SetDebug("esp: Assembly-CSharp image not found"); return false; }

    Il2CppClass* bm = p_class_from_name(imgCS, "", "BattleManager");
    Il2CppClass* se = p_class_from_name(imgCS, "", "ShowEntity");
    Il2CppClass* sp = p_class_from_name(imgCS, "", "ShowPlayer");
    if (!bm || !se) { SetDebug("esp: BattleManager/ShowEntity class not found"); return false; }

    f_bmInstance = p_get_field(bm, "Instance");
    f_localPlayer = p_get_field(bm, "m_LocalPlayerShow");
    f_showPlayers = p_get_field(bm, "m_ShowPlayers");
    f_showMonsters = p_get_field(bm, "m_ShowMonsters");
    f_hp = p_get_field(se, "m_Hp");
    f_hpMax = p_get_field(se, "m_HpMax");
    f_pos = p_get_field(se, "m_vCachePosition");
    f_camp = p_get_field(se, "m_EntityCampType");
    f_bDeath = p_get_field(se, "m_bDeath");
    f_isPlayer = p_get_field(se, "IsPlayer");
    if (sp) f_heroName = p_get_field(sp, "m_HeroName");

    if (imgCore) {
        cls_camera = p_class_from_name(imgCore, "UnityEngine", "Camera");
        if (cls_camera) {
            m_camMain = p_get_method(cls_camera, "get_main", 0);
            m_w2s = p_get_method(cls_camera, "WorldToScreenPoint", 1);
        }
    }
    return f_bmInstance && f_showPlayers && f_hp && f_pos && f_camp;
}

static void ReadString(Il2CppObject* strObj, char* out, size_t outCap) {
    out[0] = 0;
    if (!strObj) return;
    // Il2CppString: klass(8) monitor(8) length(int32 @0x10) chars(utf16 @0x14)
    uint32_t len = 0;
    memcpy(&len, (uint8_t*)strObj + 0x10, 4);
    const uint16_t* chars = (const uint16_t*)((uint8_t*)strObj + 0x14);
    size_t n = len < outCap - 1 ? len : outCap - 1;
    for (size_t i = 0; i < n; i++) {
        uint16_t c = chars[i];
        out[i] = c < 0x80 ? (char)c : '?';
    }
    out[n] = 0;
}

// Il2Cpp List<T>: _items @+0x10, _size @+0x18. Array data @+0x20.
static size_t ListCount(Il2CppObject* list, Il2CppObject*** outItems) {
    *outItems = nullptr;
    if (!list) return 0;
    Il2CppObject* items = nullptr;
    int32_t size = 0;
    memcpy(&items, (uint8_t*)list + 0x10, 8);
    memcpy(&size, (uint8_t*)list + 0x18, 4);
    if (!items || size < 0 || size > 512) return 0;
    *outItems = (Il2CppObject**)((uint8_t*)items + 0x20);
    return (size_t)size;
}

static bool WorldToScreen(const Vec3& world, float dispW, float dispH, ImVec2& out) {
    if (!cls_camera || !m_camMain || !m_w2s) return false;
    Il2CppException* exc = nullptr;
    Il2CppObject* cam = p_invoke(m_camMain, nullptr, nullptr, &exc);
    if (!cam || exc) return false;
    Vec3 arg = world;
    void* args[1] = {&arg};
    Il2CppObject* res = p_invoke(m_w2s, cam, args, &exc);
    if (!res || exc) return false;
    Vec3* sp = (Vec3*)p_unbox(res);
    if (!sp || sp->z < 0.1f) return false; // behind camera
    out = ImVec2(sp->x, dispH - sp->y);
    (void)dispW;
    return true;
}

void EspUpdate() {
    Features& feat = Feat();
    feat.entities.clear();
    if (!Resolve()) return;

    Il2CppObject* bm = nullptr;
    p_field_static_get(f_bmInstance, &bm);
    if (!bm) { SetDebug("esp: BattleManager.Instance null (not in match?)"); return; }

    Il2CppObject* local = nullptr;
    if (f_localPlayer) p_field_get(bm, f_localPlayer, &local);
    int localCamp = 1;
    Vec3 localPos = {0, 0, 0};
    if (local) {
        int32_t c = 0;
        p_field_get(local, f_camp, &c);
        localCamp = c;
        p_field_get(local, f_pos, &localPos);
    }

    float dispW = ImGui::GetIO().DisplaySize.x;
    float dispH = ImGui::GetIO().DisplaySize.y;
    // Unity W2S returns framebuffer pixels; ImGui draws in points.
    float fbScale = ImGui::GetIO().DisplayFramebufferScale.x > 0 ? ImGui::GetIO().DisplayFramebufferScale.x : 1.0f;
    float dispHPx = dispH * fbScale;

    auto processList = [&](Il2CppField* listField, int kind) {
        if (!listField) return;
        Il2CppObject* list = nullptr;
        p_field_get(bm, listField, &list);
        Il2CppObject** items = nullptr;
        size_t count = ListCount(list, &items);
        if (!items) return;
        int enemyCamp = (localCamp == 1) ? 2 : 1;
        for (size_t i = 0; i < count; i++) {
            Il2CppObject* e = items[i];
            if (!e) continue;
            EntityInfo info = {};
            info.kind = kind;
            int32_t hp = 0, hpMax = 1, camp = 0;
            uint8_t death = 0;
            p_field_get(e, f_hp, &hp);
            if (f_hpMax) p_field_get(e, f_hpMax, &hpMax);
            p_field_get(e, f_camp, &camp);
            if (f_bDeath) p_field_get(e, f_bDeath, &death);
            Vec3 pos = {};
            p_field_get(e, f_pos, &pos);
            info.alive = !death && hp > 0;
            info.health = hpMax > 0 ? (float)hp * 100.0f / (float)hpMax : 0;
            if (kind == 0) {
                info.isEnemy = (camp == enemyCamp);
                if (f_heroName) {
                    Il2CppObject* nm = nullptr;
                    p_field_get(e, f_heroName, &nm);
                    ReadString(nm, info.name, sizeof(info.name));
                }
            } else {
                info.isEnemy = true;
                strncpy(info.name, "Monster", sizeof(info.name) - 1);
            }
            float dx = pos.x - localPos.x, dy = pos.y - localPos.y, dz = pos.z - localPos.z;
            info.distM = std::sqrt(dx * dx + dy * dy + dz * dz);
            ImVec2 scr;
            if (WorldToScreen(pos, dispW, dispHPx, scr)) {
                info.screenPos = ImVec2(scr.x / fbScale, scr.y / fbScale);
                feat.entities.push_back(info);
            }
        }
    };

    processList(f_showPlayers, 0);
    processList(f_showMonsters, 1);
    snprintf(g_debug, sizeof(g_debug), "esp: ok, entities=%zu cam=%s",
             feat.entities.size(), cls_camera ? "yes" : "no");
}
