#import "Overlay.h"
#import <MetalKit/MetalKit.h>
#include "imgui.h"
#include "imgui_impl_metal.h"
#include "Menu.h"
#include "Esp.h"
#include "GameEsp.h"

// Full-screen passthrough window; only the menu rect receives touches.
@interface OverlayWindow : UIWindow
@end
@implementation OverlayWindow
- (UIView*)hitTest:(CGPoint)point withEvent:(UIEvent*)event {
    UIView* v = [super hitTest:point withEvent:event];
    if (!v) return nil;
    // Only the menu rect gets touches; everywhere else passes through to the game.
    if (!CGRectContainsPoint(MenuLastRect(), point)) return nil;
    return v;
}
@end

@interface OverlayVC : UIViewController <MTKViewDelegate>
@property (nonatomic, strong) MTKView* mtkView;
@property (nonatomic, strong) id<MTLDevice> device;
@property (nonatomic, strong) id<MTLCommandQueue> queue;
@end

@implementation OverlayVC
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.clearColor;
    self.device = MTLCreateSystemDefaultDevice();
    self.mtkView = [[MTKView alloc] initWithFrame:self.view.bounds device:self.device];
    self.mtkView.delegate = self;
    self.mtkView.clearColor = MTLClearColorMake(0, 0, 0, 0);
    self.mtkView.backgroundColor = UIColor.clearColor;
    [self.view addSubview:self.mtkView];
    self.queue = [self.device newCommandQueue];

    IMGUI_CHECKVERSION();
    ImGui::CreateContext();
    ImGuiIO& io = ImGui::GetIO();
    io.IniFilename = nullptr;
    MenuApplyStyle();
    ImGui_ImplMetal_Init(self.device);
}

- (void)drawInMTKView:(MTKView*)view {
    ImGuiIO& io = ImGui::GetIO();
    // Coordinates in points; framebuffer scale handles retina pixels.
    io.DisplaySize = ImVec2(view.bounds.size.width, view.bounds.size.height);
    CGFloat scale = view.contentScaleFactor > 0 ? view.contentScaleFactor : 1.0;
    io.DisplayFramebufferScale = ImVec2((float)scale, (float)scale);

    id<MTLCommandBuffer> cmd = [self.queue commandBuffer];
    MTLRenderPassDescriptor* desc = view.currentRenderPassDescriptor;
    if (!desc) return;
    desc.colorAttachments[0].clearColor = MTLClearColorMake(0, 0, 0, 0);
    desc.colorAttachments[0].loadAction = MTLLoadActionClear;
    desc.colorAttachments[0].storeAction = MTLStoreActionStore;

    ImGui_ImplMetal_NewFrame(desc);
    ImGui::NewFrame();
    EspUpdate(); // fill entities from game memory
    EspDraw();   // in-game ESP under the menu
    MenuDraw();
    ImGui::Render();

    id<MTLRenderCommandEncoder> enc = [cmd renderCommandEncoderWithDescriptor:desc];
    ImGui_ImplMetal_RenderDrawData(ImGui::GetDrawData(), cmd, enc);
    [enc endEncoding];
    [cmd presentDrawable:view.currentDrawable];
    [cmd commit];
}

- (void)drawableSizeWillChange:(MTKView*)view size:(CGSize)size {}

// Touch -> ImGui mouse events (menu rect gating done in window hitTest)
- (void)touchesBegan:(NSSet<UITouch*>*)touches withEvent:(UIEvent*)event {
    UITouch* t = touches.anyObject;
    CGPoint p = [t locationInView:self.view];
    ImGuiIO& io = ImGui::GetIO();
    io.AddMousePosEvent(p.x, p.y);
    io.AddMouseButtonEvent(0, true);
}
- (void)touchesMoved:(NSSet<UITouch*>*)touches withEvent:(UIEvent*)event {
    UITouch* t = touches.anyObject;
    CGPoint p = [t locationInView:self.view];
    ImGui::GetIO().AddMousePosEvent(p.x, p.y);
}
- (void)touchesEnded:(NSSet<UITouch*>*)touches withEvent:(UIEvent*)event {
    ImGui::GetIO().AddMouseButtonEvent(0, false);
}
- (void)touchesCancelled:(NSSet<UITouch*>*)touches withEvent:(UIEvent*)event {
    ImGui::GetIO().AddMouseButtonEvent(0, false);
}
@end

static OverlayWindow* g_window = nil;

void OverlayAttach() {
    UIWindowScene* scene = nil;
    for (UIScene* s in UIApplication.sharedApplication.connectedScenes) {
        if ([s isKindOfClass:[UIWindowScene class]]) { scene = (UIWindowScene*)s; break; }
    }
    CGRect bounds = UIScreen.mainScreen.bounds;
    g_window = [[OverlayWindow alloc] initWithFrame:bounds];
    if (scene) g_window.windowScene = scene;
    g_window.windowLevel = UIWindowLevelAlert + 100;
    g_window.backgroundColor = UIColor.clearColor;
    g_window.rootViewController = [[OverlayVC alloc] init];
    g_window.hidden = NO;
}
