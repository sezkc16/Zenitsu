#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#include <sys/sysctl.h>
#include "Hooks.h"
#include "Scanner.h"
#include "Offsets.h"
#include "dobby.h"

// ---- example game hook (fill pattern from Il2CppDumper + IDA) ----
// typedef void (*PlayerUpdate_t)(void* self);
// static PlayerUpdate_t orig_PlayerUpdate = nullptr;
// static void hook_PlayerUpdate(void* self) {
//     orig_PlayerUpdate(self);
//     // your feature code here
// }

static void InstallGameHooks() {
    const char* pattern = Offsets().playerUpdatePattern;
    if (!pattern) return; // no pattern configured yet
    uintptr_t addr = ScanPattern("UnityFramework", pattern);
    if (!addr) {
        NSLog(@"[Zenitsu] pattern not found: %s", pattern);
        return;
    }
    addr += Offsets().playerUpdateOffset;
    NSLog(@"[Zenitsu] found target at %p", (void*)addr);
    // DobbyHook((void*)addr, (void*)hook_PlayerUpdate, (void**)&orig_PlayerUpdate);
}

// ---- anti-debug: clear P_TRACED flag via sysctl ----
static void AntiDebug() {
    int mib[4] = {CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()};
    struct kinfo_proc kp;
    size_t len = sizeof(kp);
    if (sysctl(mib, 4, &kp, &len, nullptr, 0) == 0) {
        kp.kp_proc.p_flag &= ~P_TRACED;
        sysctl(mib, 4, &kp, &len, nullptr, 0);
    }
}

// ---- anti-cheat SDK bypass stubs ----
// The original binary hooked NetEase ACE classes (BDGPManager etc).
// Replace these with your own RE findings: swizzle the check methods
// to return "clean" results. Skeleton only — fill selectors from IDA.
static void InstallObjCBypasses() {
    // Example (uncomment after confirming class/method names in your game build):
    // Class cls = objc_getClass("BDGPManager");
    // if (cls) { /* swizzle check method to no-op */ }
}

void InstallHooks() {
    AntiDebug();
    InstallObjCBypasses();
    InstallGameHooks();
}

void RemoveHooks() {
    // DobbyDestroy on each hooked address if you hook any.
}
