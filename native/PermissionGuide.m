#import <AppKit/AppKit.h>
#import <CoreGraphics/CoreGraphics.h>

#import "PermissionGuide.h"
#ifdef MPG_ACCESSIBILITY
#import <ApplicationServices/ApplicationServices.h>
#endif

// Keep translations in the implementation so direct AppKit users need no resource bundle.
typedef struct {
    __unsafe_unretained NSString *locale;
    __unsafe_unretained NSString *screen;
    __unsafe_unretained NSString *accessibility;
    __unsafe_unretained NSString *input;
    __unsafe_unretained NSString *disk;
    __unsafe_unretained NSString *drag;
    __unsafe_unretained NSString *instruction;
    __unsafe_unretained NSString *finder;
    __unsafe_unretained NSString *close;
} MPGText;

static const MPGText translations[] = {
    { @"en", @"Allow screen recording", @"Allow accessibility access",
      @"Allow input monitoring", @"Allow full disk access", @"Drag to list",
      @"Drag the app into the list, then switch it on.", @"Reveal in Finder", @"Close" },
    { @"zh-Hans", @"开启屏幕录制权限", @"开启辅助功能权限",
      @"开启输入监控权限", @"开启完全磁盘访问权限", @"拖到列表",
      @"将左侧图标拖入列表，打开对应开关。", @"在访达中显示应用", @"关闭" },
    { @"zh-Hant", @"開啟螢幕錄製權限", @"開啟輔助使用權限",
      @"開啟輸入監控權限", @"開啟完整磁碟取用權限", @"拖到列表",
      @"將左側圖示拖入列表，開啟對應的開關。", @"在 Finder 中顯示", @"關閉" },
    { @"ja", @"画面収録を許可", @"アクセシビリティを許可",
      @"入力監視を許可", @"フルディスクアクセスを許可", @"ドラッグ",
      @"左のアイコンをリストにドラッグしてオンにします。", @"Finder で表示", @"閉じる" },
    { @"ko", @"화면 기록 허용", @"손쉬운 사용 허용",
      @"입력 모니터링 허용", @"전체 디스크 접근 허용", @"드래그",
      @"아이콘을 목록으로 드래그한 후 스위치를 켜세요.", @"Finder에서 보기", @"닫기" },
    { @"fr", @"Autoriser la capture d’écran", @"Autoriser l’accessibilité",
      @"Autoriser le suivi de la saisie", @"Autoriser l’accès complet au disque", @"Faire glisser",
      @"Glissez l’app dans la liste, puis activez-la.", @"Afficher dans le Finder", @"Fermer" },
    { @"de", @"Bildschirmaufnahme erlauben", @"Bedienungshilfen erlauben",
      @"Eingabeüberwachung erlauben", @"Festplattenvollzugriff erlauben", @"Ziehen",
      @"App in die Liste ziehen und aktivieren.", @"Im Finder zeigen", @"Schließen" },
    { @"es", @"Permitir grabar la pantalla", @"Permitir acceso de accesibilidad",
      @"Permitir controlar la entrada", @"Permitir acceso total al disco", @"Arrastrar",
      @"Arrastra la app a la lista y actívala.", @"Mostrar en Finder", @"Cerrar" },
};

static const MPGText *PreferredText(NSArray<NSString *> *languages) {
    for (NSString *language in languages) {
        NSLocale *locale = [NSLocale localeWithLocaleIdentifier:language];
        NSString *key = locale.languageCode;
        if ([key isEqualToString:@"zh"]) {
            BOOL traditional = [locale.scriptCode isEqualToString:@"Hant"] ||
                (!locale.scriptCode && [@[@"TW", @"HK", @"MO"] containsObject:locale.countryCode]);
            key = traditional ? @"zh-Hant" : @"zh-Hans";
        }
        for (size_t i = 0; i < sizeof(translations) / sizeof(translations[0]); i++)
            if ([translations[i].locale isEqualToString:key])
                return &translations[i];
    }
    return &translations[0];
}

static NSString *HostName(void) {
    NSBundle *host = NSBundle.mainBundle;
    for (NSString *key in @[ @"CFBundleDisplayName", @"CFBundleName" ]) {
        NSString *name = [host objectForInfoDictionaryKey:key];
        if (name.length)
            return name;
    }
    return NSProcessInfo.processInfo.processName;
}

// Only the current application bundle can be offered to System Settings.
static NSURL *AppURL(void) {
    NSURL *url = NSBundle.mainBundle.bundleURL;
    return [url.pathExtension.lowercaseString isEqualToString:@"app"] ? url : nil;
}

static NSString *SettingsPane(MPGPermission kind) {
    switch (kind) {
    case MPGScreenRecording: return @"Privacy_ScreenCapture";
#ifdef MPG_ACCESSIBILITY
    case MPGAccessibility: return @"Privacy_Accessibility";
#endif
#ifdef MPG_INPUT_MONITORING
    case MPGInputMonitoring: return @"Privacy_ListenEvent";
#endif
#ifdef MPG_FULL_DISK_ACCESS
    case MPGFullDiskAccess: return @"Privacy_AllFiles";
#endif
    }
    return nil;
}

static MPGState Authorization(MPGPermission kind) {
    switch (kind) {
    case MPGScreenRecording: return CGPreflightScreenCaptureAccess() ? MPGGranted : MPGRequired;
#ifdef MPG_ACCESSIBILITY
    case MPGAccessibility: return AXIsProcessTrusted() ? MPGGranted : MPGRequired;
#endif
#ifdef MPG_INPUT_MONITORING
    case MPGInputMonitoring: return CGPreflightListenEventAccess() ? MPGGranted : MPGRequired;
#endif
#ifdef MPG_FULL_DISK_ACCESS
    // Do not probe private files or infer a grant from a successful drop.
    case MPGFullDiskAccess: return MPGManual;
#endif
    }
    return MPGUnsupported;
}

@interface MPGAppTile : NSView <NSDraggingSource>
@property(nonatomic) BOOL dragging;
@end

@implementation MPGAppTile
- (BOOL)acceptsFirstMouse:(NSEvent *)event {
    return YES;
}
- (NSView *)hitTest:(NSPoint)point {
    return [super hitTest:point] ? self : nil;
}
- (void)resetCursorRects {
    [self addCursorRect:self.bounds cursor:NSCursor.openHandCursor];
}
- (void)mouseDown:(NSEvent *)event {
    // Keep the mouse sequence on the tile so mouseDragged starts the file drag.
    self.dragging = NO;
}
- (void)mouseDragged:(NSEvent *)event {
    NSURL *url = AppURL();
    if (!url || self.dragging)
        return;
    NSPoint p = [self convertPoint:event.locationInWindow fromView:nil];
    NSDraggingItem *item = [self dragItem:url atPoint:p];
    self.dragging = YES;
    [self beginDraggingSessionWithItems:@[ item ] event:event source:self];
}
- (NSDraggingItem *)dragItem:(NSURL *)url atPoint:(NSPoint)p {
    NSPasteboardItem *bundle = [NSPasteboardItem new];
    [bundle setString:url.absoluteString forType:NSPasteboardTypeFileURL];
    [bundle setString:url.path forType:NSPasteboardTypeString];
    NSDraggingItem *item = [[NSDraggingItem alloc] initWithPasteboardWriter:bundle];
    [item setDraggingFrame:NSMakeRect(p.x - 24, p.y - 24, 48, 48) contents:NSApp.applicationIconImage];
    return item;
}
- (NSDragOperation)draggingSession:(NSDraggingSession *)session
    sourceOperationMaskForDraggingContext:(NSDraggingContext)context {
    return NSDragOperationCopy;
}
- (void)draggingSession:(NSDraggingSession *)session
           endedAtPoint:(NSPoint)screenPoint
              operation:(NSDragOperation)operation {
    self.dragging = NO;
}
@end

@interface MPGGuidePanel : NSPanel
@property(nonatomic, strong) NSTimer *follow;
@property(nonatomic, strong) MPGAppTile *tile;
@property(nonatomic) MPGPermission permission;
@property(nonatomic) NSTimeInterval started;
@property(nonatomic) NSRect lastBounds;
@property(nonatomic) NSUInteger stableSamples;
- (instancetype)initForPermission:(MPGPermission)permission;
- (instancetype)initForPermission:(MPGPermission)permission languages:(NSArray<NSString *> *)languages;
@end

static MPGGuidePanel *guide;

static NSTextField *Label(NSString *s, CGFloat size, BOOL bold, NSRect rect) {
    NSTextField *label = [NSTextField labelWithString:s];
    label.font = [NSFont systemFontOfSize:size weight:bold ? NSFontWeightSemibold : NSFontWeightRegular];
    label.textColor = bold ? NSColor.labelColor : NSColor.secondaryLabelColor;
    label.frame = rect;
    return label;
}

@implementation MPGGuidePanel
- (instancetype)initForPermission:(MPGPermission)permission {
    return [self initForPermission:permission languages:NSLocale.preferredLanguages];
}

- (instancetype)initForPermission:(MPGPermission)permission languages:(NSArray<NSString *> *)languages {
    self = [super initWithContentRect:NSMakeRect(0, 0, 442, 88)
                            styleMask:NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel
                              backing:NSBackingStoreBuffered
                                defer:NO];
    if (!self)
        return nil;
    self.permission = permission;
    self.started = NSProcessInfo.processInfo.systemUptime;
    self.title = HostName();
    self.floatingPanel = YES;
    self.level = NSFloatingWindowLevel;
    self.hidesOnDeactivate = NO;
    self.releasedWhenClosed = NO;
    self.opaque = NO;
    self.backgroundColor = NSColor.clearColor;
    self.hasShadow = YES;
    self.movable = NO;
    self.collectionBehavior =
        NSWindowCollectionBehaviorCanJoinAllSpaces | NSWindowCollectionBehaviorFullScreenAuxiliary;
    NSVisualEffectView *bg = [[NSVisualEffectView alloc] initWithFrame:self.contentView.bounds];
    bg.material = NSVisualEffectMaterialPopover;
    bg.state = NSVisualEffectStateActive;
    // A layer clip alone leaves the window's backdrop and shadow rectangular.
    CGFloat radius = 15;
    CGFloat side = 2 * radius + 1;
    NSImage *mask = [NSImage imageWithSize:NSMakeSize(side, side) flipped:NO
                            drawingHandler:^BOOL(NSRect rect) {
        [NSColor.blackColor setFill];
        [[NSBezierPath bezierPathWithRoundedRect:rect xRadius:radius yRadius:radius] fill];
        return YES;
    }];
    mask.capInsets = NSEdgeInsetsMake(radius, radius, radius, radius);
    mask.resizingMode = NSImageResizingModeStretch;
    bg.maskImage = mask;
    self.contentView = bg;
    const MPGText *text = PreferredText(languages);
    self.tile = [[MPGAppTile alloc] initWithFrame:NSMakeRect(12, 12, 118, 64)];
    self.tile.wantsLayer = YES;
    self.tile.layer.cornerRadius = 10;
    self.tile.layer.backgroundColor = [NSColor colorWithSRGBRed:.388 green:.40 blue:.945 alpha:.15].CGColor;
    NSImageView *icon = [NSImageView imageViewWithImage:NSApp.applicationIconImage];
    icon.frame = NSMakeRect(5, 12, 40, 40);
    [self.tile addSubview:icon];
    NSTextField *name = Label(self.title, 13, YES, NSMakeRect(46, 31, 70, 18));
    name.lineBreakMode = NSLineBreakByTruncatingTail;
    self.tile.toolTip = self.title;
    [self.tile addSubview:name];
    [self.tile addSubview:Label(text->drag, 11, NO, NSMakeRect(46, 15, 72, 16))];
    [bg addSubview:self.tile];
    NSString *title = permission == MPGScreenRecording ? text->screen : text->accessibility;
#ifdef MPG_INPUT_MONITORING
    if (permission == MPGInputMonitoring) title = text->input;
#endif
#ifdef MPG_FULL_DISK_ACCESS
    if (permission == MPGFullDiskAccess) title = text->disk;
#endif
    [bg addSubview:Label(title, 14, YES, NSMakeRect(143, 54, 260, 21))];
    [bg addSubview:Label(text->instruction, 12, NO, NSMakeRect(143, 34, 288, 18))];
    NSButton *finder = [NSButton buttonWithTitle:text->finder
                                          target:self
                                          action:@selector(reveal:)];
    finder.bordered = NO;
    finder.contentTintColor = NSColor.controlAccentColor;
    finder.font = [NSFont systemFontOfSize:12];
    finder.alignment = NSTextAlignmentLeft;
    finder.frame = NSMakeRect(143, 10, 175, 21);
    [bg addSubview:finder];
    NSButton *close;
    if (@available(macOS 11, *)) {
        NSImage *symbol = [NSImage imageWithSystemSymbolName:@"xmark.circle.fill"
                                   accessibilityDescription:text->close];
        close = [NSButton buttonWithImage:symbol target:self action:@selector(dismiss:)];
    } else {
        close = [NSButton buttonWithTitle:@"×" target:self action:@selector(dismiss:)];
    }
    close.accessibilityLabel = text->close;
    close.bordered = NO;
    close.frame = NSMakeRect(409, 55, 24, 24);
    [bg addSubview:close];
    return self;
}
- (void)reveal:(id)sender {
    [NSWorkspace.sharedWorkspace activateFileViewerSelectingURLs:@[ AppURL() ]];
}
- (void)dismiss:(id)sender {
    [self close];
}
- (void)close {
    [self.follow invalidate];
    self.follow = nil;
    [super close];
    if (guide == self)
        guide = nil;
}
- (NSRect)settingsWindowBounds {
    // Settings can stay on screen while Finder or a system dialog has focus.
    NSRunningApplication *settings =
        [NSRunningApplication runningApplicationsWithBundleIdentifier:@"com.apple.systempreferences"].firstObject ?:
        [NSRunningApplication runningApplicationsWithBundleIdentifier:@"com.apple.SystemSettings"].firstObject;
    if (!settings || settings.hidden)
        return NSZeroRect;
    // CG window bounds are top-down, while AppKit is bottom-up. No accessibility permission needed.
    NSArray *windows = CFBridgingRelease(CGWindowListCopyWindowInfo(
        kCGWindowListOptionOnScreenOnly | kCGWindowListExcludeDesktopElements, kCGNullWindowID));
    for (NSDictionary *info in windows) {
        if ([info[(id)kCGWindowOwnerPID] intValue] != settings.processIdentifier ||
            [info[(id)kCGWindowLayer] intValue] != 0)
            continue;
        CGRect frame;
        if (CGRectMakeWithDictionaryRepresentation((__bridge CFDictionaryRef)info[(id)kCGWindowBounds],
                                                   &frame) &&
            frame.size.width > 490 && frame.size.height > 330) {
            return NSMakeRect(frame.origin.x,
                              NSMaxY(NSScreen.screens.firstObject.frame) - CGRectGetMaxY(frame),
                              frame.size.width, frame.size.height);
        }
    }
    return NSZeroRect;
}
- (void)tick:(NSTimer *)timer {
    if (self.tile.dragging)
        return;
    NSTimeInterval elapsed = NSProcessInfo.processInfo.systemUptime - self.started;
    if (elapsed >= 180 || Authorization(self.permission) == MPGGranted) {
        [self close];
        return;
    }
    NSRect bounds = [self settingsWindowBounds];
    if (NSIsEmptyRect(bounds)) {
        self.stableSamples = 0;
        [self orderOut:nil];
        return;
    }
    // The deep link can activate Settings before pane navigation finishes. Wait for
    // two stable polling intervals (~0.9s), then follow movement without delay.
    const NSUInteger requiredSamples = 3;
    if (self.stableSamples < requiredSamples) {
        self.stableSamples = NSEqualRects(bounds, self.lastBounds) ? self.stableSamples + 1 : 1;
        self.lastBounds = bounds;
        if (self.stableSamples < requiredSamples)
            return;
    }
    NSScreen *screen = NSScreen.mainScreen;
    for (NSScreen *candidate in NSScreen.screens) {
        if (NSPointInRect(NSMakePoint(NSMidX(bounds), NSMidY(bounds)), candidate.frame))
            screen = candidate;
    }
    NSRect safe = NSInsetRect(screen.visibleFrame, 10, 10);
    CGFloat w = self.frame.size.width, h = self.frame.size.height;
    CGFloat y = NSMinY(bounds) - h - 10;
    if (y < NSMinY(safe))
        y = NSMaxY(bounds) + h + 10 <= NSMaxY(safe) ? NSMaxY(bounds) + 10 : NSMinY(bounds) + 16;
    NSPoint pos = NSMakePoint(NSMaxX(bounds) - w - 18, y);
    pos.x = MAX(NSMinX(safe), MIN(pos.x, NSMaxX(safe) - w));
    pos.y = MAX(NSMinY(safe), MIN(pos.y, NSMaxY(safe) - h));
    [self setFrameOrigin:pos];
    if (!self.visible)
        [self orderFrontRegardless];
}
@end

MPGState MPGReadStatus(MPGPermission permission) {
    if (!NSThread.isMainThread) return MPGWrongThread;
    MPGState state = Authorization(permission);
    if (guide && guide.permission == permission && (state == MPGRequired || state == MPGManual))
        return MPGGuiding;
    return state;
}

MPGState MPGOpenSettings(MPGPermission permission) {
    if (!NSThread.isMainThread) return MPGWrongThread;
    NSString *pane = SettingsPane(permission);
    if (!pane) return MPGUnsupported;
    if (!AppURL()) return MPGInvalidHost;
    NSString *link = [@"x-apple.systempreferences:com.apple.preference.security?" stringByAppendingString:pane];
    if (![NSWorkspace.sharedWorkspace openURL:[NSURL URLWithString:link]]) return MPGOpenFailed;
    [guide close];
    if (Authorization(permission) == MPGGranted) return MPGGranted;
    guide = [[MPGGuidePanel alloc] initForPermission:permission];
    if (!guide) return MPGOpenFailed;
    guide.follow = [NSTimer scheduledTimerWithTimeInterval:.45
                                                    target:guide
                                                  selector:@selector(tick:)
                                                  userInfo:nil
                                                   repeats:YES];
    return MPGGuiding;
}

MPGState MPGDismiss(MPGPermission permission) {
    if (!NSThread.isMainThread)
        return MPGWrongThread;
    if (guide && guide.permission == permission)
        [guide close];
    return MPGReadStatus(permission);
}
