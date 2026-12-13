#import <Foundation/Foundation.h>
#import "Overlay.h"
#import "Hooks.h"

// Dylib entry point. Waits a couple of seconds so the game finishes its own
// startup (Unity ready), then attaches overlay + hooks.
__attribute__((constructor))
static void ZenitsuInit() {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.5 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        InstallHooks();
        OverlayAttach();
    });
}
