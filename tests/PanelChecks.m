// Offscreen AppKit fixture. Never opens Settings, changes permissions or initiates a real drag.
#import "../native/PermissionGuide.m"

@interface OffscreenGuide : MPGGuidePanel
@property(nonatomic) NSRect settingsWindowBounds;
@property(nonatomic) BOOL shown;
@end

@implementation OffscreenGuide
- (void)orderFrontRegardless { self.shown = YES; }
- (void)orderOut:(id)sender { self.shown = NO; }
@end

static void CheckWindowTracking(void) {
    OffscreenGuide *panel = [[OffscreenGuide alloc] initForPermission:MPGFullDiskAccess];
    panel.started -= 5;
    [panel tick:nil];
    NSCAssert(!panel.shown, @"no detached fallback while waiting for Settings");
    panel.settingsWindowBounds = NSMakeRect(100, 100, 740, 625);
    [panel tick:nil];
    NSCAssert(!panel.shown, @"wait for pane navigation");
    panel.settingsWindowBounds = NSMakeRect(100, 100, 740, 700);
    [panel tick:nil];
    [panel tick:nil];
    NSCAssert(!panel.shown, @"resizing restarts the wait");
    [panel tick:nil];
    NSCAssert(panel.shown, @"follow stable Settings even when another app has focus");
    panel.settingsWindowBounds = NSOffsetRect(panel.settingsWindowBounds, 20, 0);
    [panel tick:nil];
    NSCAssert(panel.shown, @"keep following during movement");
    panel.settingsWindowBounds = NSZeroRect;
    [panel tick:nil];
    NSCAssert(!panel.shown, @"hide when Settings leaves the screen");
    panel.settingsWindowBounds = NSMakeRect(100, 100, 740, 700);
    [panel tick:nil];
    NSCAssert(!panel.shown, @"wait again when the same window returns");
    [panel tick:nil];
    [panel tick:nil];
    NSCAssert(panel.shown, @"resume following the restored window");
    [panel close];
}

static void CheckPanelMask(void) {
    MPGGuidePanel *panel = [[MPGGuidePanel alloc] initForPermission:MPGScreenRecording];
    NSVisualEffectView *background = (NSVisualEffectView *)panel.contentView;
    NSImage *mask = background.maskImage;
    NSCAssert(!panel.opaque && panel.backgroundColor.alphaComponent == 0 && mask,
              @"mask the backdrop as well as the panel contents");
    NSBitmapImageRep *pixels = [NSBitmapImageRep imageRepWithData:mask.TIFFRepresentation];
    NSInteger x = pixels.pixelsWide - 1, y = pixels.pixelsHigh - 1;
    NSCAssert([pixels colorAtX:0 y:0].alphaComponent == 0 &&
              [pixels colorAtX:x y:0].alphaComponent == 0 &&
              [pixels colorAtX:0 y:y].alphaComponent == 0 &&
              [pixels colorAtX:x y:y].alphaComponent == 0 &&
              [pixels colorAtX:x / 2 y:y / 2].alphaComponent == 1,
              @"transparent corners and solid center");
    [panel close];
}

static void CheckLocalizedPanels(void) {
    NSDictionary *cases = @{
        @"zh": @"zh-Hans", @"zh-CN": @"zh-Hans", @"zh-Hans-HK": @"zh-Hans",
        @"zh-TW": @"zh-Hant", @"zh_HK": @"zh-Hant", @"zh-MO": @"zh-Hant",
        @"zh-Hant-CN": @"zh-Hant", @"ja-JP": @"ja", @"ko-KR": @"ko",
        @"de-AT": @"de", @"es-MX": @"es", @"fr-CA": @"fr", @"en-GB": @"en",
    };
    NSCAssert([PreferredText(@[])->locale isEqual:@"en"], @"empty fallback");
    NSCAssert([PreferredText(@[@"it"])->locale isEqual:@"en"], @"unsupported fallback");
    for (NSString *tag in cases) {
        NSArray *languages = @[@"it-IT", tag, @"en"];
        const MPGText *text = PreferredText(languages);
        NSCAssert([text->locale isEqual:cases[tag]], @"%@ resolved to %@", tag, text->locale);
        for (NSNumber *kind in @[@(MPGScreenRecording), @(MPGAccessibility), @(MPGInputMonitoring), @(MPGFullDiskAccess)]) {
            MPGGuidePanel *panel = [[MPGGuidePanel alloc] initForPermission:kind.unsignedCharValue
                                                                 languages:languages];
            NSMutableSet *visible = [NSMutableSet set];
            for (NSView *view in [panel.contentView.subviews arrayByAddingObjectsFromArray:panel.tile.subviews]) {
                if ([view isKindOfClass:NSTextField.class]) {
                    NSTextField *label = (NSTextField *)view;
                    [visible addObject:label.stringValue];
                    if (![label.stringValue isEqual:panel.title])
                        NSCAssert(label.intrinsicContentSize.width <= NSWidth(label.frame),
                                  @"Too wide: %@ (%g)", label.stringValue, label.intrinsicContentSize.width);
                } else if ([view isKindOfClass:NSButton.class]) {
                    NSButton *button = (NSButton *)view;
                    [visible addObject:button.image ? button.accessibilityLabel : button.title];
                    NSCAssert(button.intrinsicContentSize.width <= NSWidth(button.frame),
                              @"Too wide: %@", button.title);
                }
            }
            NSString *title = kind.unsignedCharValue == MPGScreenRecording ? text->screen : text->accessibility;
            if (kind.unsignedCharValue == MPGInputMonitoring) title = text->input;
            if (kind.unsignedCharValue == MPGFullDiskAccess) title = text->disk;
            for (NSString *s in @[title, text->drag, text->instruction, text->finder, text->close])
                NSCAssert(s.length && [visible containsObject:s], @"Missing %@", s);
            [panel close];
        }
    }
}

static void CheckPermissionRoutes(void) {
    NSCAssert([SettingsPane(MPGInputMonitoring) isEqual:@"Privacy_ListenEvent"], @"input pane");
    NSCAssert([SettingsPane(MPGFullDiskAccess) isEqual:@"Privacy_AllFiles"], @"disk pane");
    for (int i = 4; i <= UINT8_MAX; ++i) {
        NSCAssert(!SettingsPane((MPGPermission)i), @"only drag destinations are allowed");
        NSCAssert(MPGReadStatus((MPGPermission)i) == MPGUnsupported, @"unsupported state");
    }
    NSCAssert(MPGReadStatus(MPGFullDiskAccess) == MPGManual, @"disk access requires manual verification");
    guide = [[MPGGuidePanel alloc] initForPermission:MPGFullDiskAccess];
    NSCAssert(MPGReadStatus(MPGFullDiskAccess) == MPGGuiding, @"active disk guide");
    NSCAssert(MPGDismiss(MPGFullDiskAccess) == MPGManual, @"dismissal is not authorization");
    NSCAssert(!guide, @"dismissal releases the panel");
}

int main(void) {
    @autoreleasepool {
        NSApplication *app = NSApplication.sharedApplication;
        [app setActivationPolicy:NSApplicationActivationPolicyProhibited];
        CheckPanelMask();
        CheckWindowTracking();
        CheckLocalizedPanels();
        CheckPermissionRoutes();
        NSCAssert([HostName() isEqualToString:@"Atlas Viewer"], @"use CFBundleDisplayName");
        NSCAssert([SettingsPane(MPGScreenRecording) isEqualToString:@"Privacy_ScreenCapture"],
                  @"recording pane");
        NSCAssert([SettingsPane(MPGAccessibility) isEqualToString:@"Privacy_Accessibility"],
                  @"accessibility pane");
        NSCAssert(MPGOpenSettings((MPGPermission)255) == MPGUnsupported, @"invalid pane");
        for (NSNumber *kind in @[@(MPGScreenRecording), @(MPGAccessibility), @(MPGInputMonitoring), @(MPGFullDiskAccess)]) {
            MPGGuidePanel *panel = [[MPGGuidePanel alloc] initForPermission:kind.unsignedCharValue];
            NSCAssert(!panel.visible && panel.floatingPanel && !panel.hidesOnDeactivate,
                      @"nonactivating panel");
            NSCAssert([panel.title isEqualToString:@"Atlas Viewer"], @"host title");
            NSCAssert([panel.tile hitTest:NSMakePoint(58, 29)] == panel.tile, @"whole app tile must drag");
            NSDraggingItem *item = [panel.tile dragItem:AppURL() atPoint:NSMakePoint(3, 7)];
            NSPasteboardItem *payload = item.item;
            NSURL *url = [NSURL URLWithString:[payload stringForType:NSPasteboardTypeFileURL]];
            NSCAssert(url.isFileURL && [url.path hasSuffix:@"Fixture App.app"], @"offer this bundle only");
            NSCAssert([url.path isEqual:[payload stringForType:NSPasteboardTypeString]],
                      @"file URL and path agree");
            panel.follow = [NSTimer scheduledTimerWithTimeInterval:60
                                                            target:panel
                                                          selector:@selector(tick:)
                                                          userInfo:nil
                                                           repeats:YES];
            NSTimer *timer = panel.follow;
            [panel close];
            NSCAssert(!timer.valid && panel.follow == nil, @"timer must stop");
        }
    }
    return 0;
}
