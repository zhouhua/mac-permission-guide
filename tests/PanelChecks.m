// Offscreen AppKit fixture. Never opens Settings, changes permissions or initiates a real drag.
#import <AVFoundation/AVFoundation.h>

// Substitute only the capture device in this test translation unit. The
// production dispatcher, Info.plist checks and polling loop stay intact.
static AVAuthorizationStatus cameraStatus = AVAuthorizationStatusNotDetermined;
static void (^cameraReply)(BOOL);
static NSUInteger requests;
@interface FixtureCaptureDevice : NSObject
@end
@implementation FixtureCaptureDevice
+ (AVAuthorizationStatus)authorizationStatusForMediaType:(AVMediaType)type {
    return cameraStatus;
}
+ (void)requestAccessForMediaType:(AVMediaType)type completionHandler:(void (^)(BOOL))reply {
    NSCAssert([type isEqual:AVMediaTypeVideo], @"missing microphone usage string must block requests");
    requests++;
    cameraReply = [reply copy];
}
@end
#define AVCaptureDevice FixtureCaptureDevice
#import "../native/PermissionGuide.m"
#undef AVCaptureDevice

static void CheckPromptFlow(void) {
    NSCAssert(MPGReadStatus(MPGCamera) == MPGRequired && requests == 0, @"checking is silent");
    NSCAssert(MPGRequest(MPGCamera) == MPGRequesting && requests == 1, @"prompt on click");
    NSCAssert(MPGRequest(MPGCamera) == MPGRequesting && requests == 1, @"coalesce repeated clicks");
    NSCAssert(MPGReadStatus(MPGCamera) == MPGRequesting, @"poll while awaiting decision");
    cameraStatus = AVAuthorizationStatusDenied;
    cameraReply(NO);
    NSCAssert(MPGReadStatus(MPGCamera) == MPGDenied, @"respect denial");
    cameraStatus = AVAuthorizationStatusRestricted;
    NSCAssert(MPGRequest(MPGCamera) == MPGRestricted && requests == 1, @"respect policy");
    cameraStatus = AVAuthorizationStatusAuthorized;
    NSCAssert(MPGRequest(MPGCamera) == MPGGranted && requests == 1, @"do not prompt after grant");
    cameraReply = nil;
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
    for (int i = 0; i <= MPGPersonalVoice; ++i) {
        MPGPermission p = (MPGPermission)i;
        NSURL *url = SettingsURL(p);
        NSCAssert([url.scheme isEqual:@"x-apple.systempreferences"], @"missing destination for %d", i);
        NSCAssert(CanDrag(p) == (p == MPGScreenRecording || p == MPGAccessibility ||
                                  p == MPGInputMonitoring || p == MPGFullDiskAccess), @"drag routing");
        NSCAssert(UsesPrompt(p) == (p >= MPGCamera), @"unexpected request strategy %d", i);
        if (UsageKey(p) && p != MPGCamera) {
            NSCAssert(CheckHost(p) == MPGMissingUsageDescription, @"fixture must fail before prompting");
        }
    }
    NSCAssert(MPGRequest(MPGMicrophone) == MPGMissingUsageDescription, @"microphone needs a purpose string");
    NSCAssert(MPGRequest((MPGPermission)255) == MPGUnsupported, @"reject unknown requests");
    NSCAssert(MPGReadStatus((MPGPermission)255) == MPGUnsupported, @"reject unknown queries");
    NSCAssert(MPGAutomationAccess("local.example", 1, 1, 0) == MPGWrongThread, @"never block AppKit");
    NSCAssert([SettingsPane(MPGInputMonitoring) isEqual:@"Privacy_ListenEvent"], @"input");
    NSCAssert([SettingsPane(MPGFullDiskAccess) isEqual:@"Privacy_AllFiles"], @"disk");
    NSCAssert([SettingsPane(MPGDocuments) isEqual:@"Privacy_FilesAndFolders"], @"documents");
    NSCAssert([UsageKey(MPGCamera) isEqual:@"NSCameraUsageDescription"], @"camera key");
    NSCAssert([UsageKey(MPGPhotosAddOnly) isEqual:@"NSPhotoLibraryAddUsageDescription"], @"add only key");
    for (int i = MPGFullDiskAccess; i <= MPGLoginItems; ++i)
        NSCAssert(MPGReadStatus((MPGPermission)i) == MPGManual, @"never infer access from opening a pane");
    MPGRequestToken *read = [MPGRequestToken new];
    read.finished = YES;
    read.expires = NSProcessInfo.processInfo.systemUptime + 3;
    notificationRead = read;
    notificationResult = MPGDenied;
    NSCAssert(MPGReadStatus(MPGNotifications) == MPGDenied && !notificationRead, @"consume async result once");
    pending[MPGCamera] = [MPGRequestToken new];
    NSCAssert(MPGReadStatus(MPGCamera) == MPGRequestFailed && !pending[MPGCamera], @"expired prompt");
}

int main(void) {
    @autoreleasepool {
        NSApplication *app = NSApplication.sharedApplication;
        [app setActivationPolicy:NSApplicationActivationPolicyProhibited];
        CheckLocalizedPanels();
        CheckPermissionRoutes();
        CheckPromptFlow();
        NSCAssert([HostName() isEqualToString:@"Atlas Viewer"], @"use CFBundleDisplayName");
        NSCAssert([SettingsPane(MPGScreenRecording) isEqualToString:@"Privacy_ScreenCapture"],
                  @"recording pane");
        NSCAssert([SettingsPane(MPGAccessibility) isEqualToString:@"Privacy_Accessibility"],
                  @"accessibility pane");
        NSCAssert(MPGOpenSettings((MPGPermission)255) == MPGUnsupported, @"invalid pane");
        for (NSNumber *kind in @[ @(MPGScreenRecording), @(MPGAccessibility) ]) {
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
