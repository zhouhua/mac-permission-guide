// Offscreen AppKit fixture. Never opens Settings, changes permissions or initiates a real drag.
#import "../native/PermissionGuide.m"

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
