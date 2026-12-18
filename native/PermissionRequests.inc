// Included by PermissionGuide.m. Only link the frameworks selected by the host.
#ifdef MPG_SETTINGS
#import <CoreServices/CoreServices.h>
#endif
#if defined(MPG_CAMERA) || defined(MPG_MICROPHONE)
#import <AVFoundation/AVFoundation.h>
#endif
#ifdef MPG_CONTACTS
#import <Contacts/Contacts.h>
#endif
#ifdef MPG_PHOTOS
#import <Photos/Photos.h>
#endif
#if defined(MPG_CALENDARS) || defined(MPG_REMINDERS)
#import <EventKit/EventKit.h>
#endif
#ifdef MPG_SPEECH_RECOGNITION
#import <Speech/Speech.h>
#endif
#ifdef MPG_LOCATION
#import <CoreLocation/CoreLocation.h>
static CLLocationManager *locationManager;
#endif
#ifdef MPG_BLUETOOTH
#import <CoreBluetooth/CoreBluetooth.h>
@interface MPGBluetoothDelegate : NSObject <CBCentralManagerDelegate>
@end
@implementation MPGBluetoothDelegate
- (void)centralManagerDidUpdateState:(CBCentralManager *)central {}
@end
#endif
#ifdef MPG_NOTIFICATIONS
#import <UserNotifications/UserNotifications.h>
#endif
#ifdef MPG_FOCUS
#import <Intents/Intents.h>
#endif
#ifdef MPG_MEDIA_LIBRARY
#import <StoreKit/StoreKit.h>
// StoreKit is the Objective-C API. MusicAuthorization requires a Swift host.
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
#endif
#ifdef MPG_PERSONAL_VOICE
#import <AVFAudio/AVFAudio.h>
#endif

static NSString *SettingsPane(MPGPermission kind) {
    switch (kind) {
    case MPGScreenRecording: return @"Privacy_ScreenCapture";
#ifdef MPG_ACCESSIBILITY
    case MPGAccessibility: return @"Privacy_Accessibility";
#endif
#ifdef MPG_SETTINGS
    case MPGInputMonitoring: return @"Privacy_ListenEvent";
    case MPGFullDiskAccess: return @"Privacy_AllFiles";
    case MPGFilesAndFolders:
    case MPGDocuments:
    case MPGDesktop:
    case MPGDownloads:
    case MPGNetworkVolumes:
    case MPGRemovableVolumes: return @"Privacy_FilesAndFolders";
    case MPGAutomation: return @"Privacy_Automation";
    case MPGLocalNetwork: return @"Privacy_LocalNetwork";
    case MPGSystemAudio: return @"Privacy_AudioCapture";
    case MPGHomeKit: return @"Privacy_HomeKit";
    case MPGAppManagement: return @"Privacy_AppBundles";
    case MPGDeveloperTools: return @"Privacy_DevTools";
    case MPGMotion: return @"Privacy_Motion";
    case MPGPasskeys: return @"Privacy_PasskeyAccess";
    case MPGRemoteDesktop: return @"Privacy_RemoteDesktop";
    case MPGPasteboard: return @"Privacy_Pasteboard";
    case MPGAppData: return @"Privacy_AppContainer";
    case MPGSensitiveContent: return @"Privacy_NudityDetection";
    case MPGPrivacySecurity: return @"";
    case MPGLoginItems: return @"LoginItems";
#endif
#ifdef MPG_CAMERA
    case MPGCamera: return @"Privacy_Camera";
#endif
#ifdef MPG_MICROPHONE
    case MPGMicrophone: return @"Privacy_Microphone";
#endif
#ifdef MPG_CONTACTS
    case MPGContacts: return @"Privacy_Contacts";
#endif
#ifdef MPG_PHOTOS
    case MPGPhotos: return @"Privacy_Photos";
    case MPGPhotosAddOnly: return @"Privacy_Photos";
#endif
#ifdef MPG_CALENDARS
    case MPGCalendars: return @"Privacy_Calendars";
    case MPGCalendarsWriteOnly: return @"Privacy_Calendars";
#endif
#ifdef MPG_REMINDERS
    case MPGReminders: return @"Privacy_Reminders";
#endif
#ifdef MPG_SPEECH_RECOGNITION
    case MPGSpeechRecognition: return @"Privacy_SpeechRecognition";
#endif
#ifdef MPG_LOCATION
    case MPGLocation: return @"Privacy_LocationServices";
#endif
#ifdef MPG_BLUETOOTH
    case MPGBluetooth: return @"Privacy_Bluetooth";
#endif
#ifdef MPG_NOTIFICATIONS
    case MPGNotifications: return @"Notifications";
#endif
#ifdef MPG_FOCUS
    case MPGFocus: return @"Privacy_Focus";
#endif
#ifdef MPG_MEDIA_LIBRARY
    case MPGMediaLibrary: return @"Privacy_Media";
#endif
#ifdef MPG_PERSONAL_VOICE
    case MPGPersonalVoice: return @"PersonalVoice";
#endif
    }
    return nil;
}

static NSURL *SettingsURL(MPGPermission kind) {
    NSString *pane = SettingsPane(kind);
    if (!pane) return nil;
    NSString *path;
    if ([pane isEqual:@"Notifications"]) {
        path = @"com.apple.Notifications-Settings.extension";
    } else if ([pane isEqual:@"LoginItems"]) {
        path = @"com.apple.LoginItems-Settings.extension";
    } else if ([pane isEqual:@"PersonalVoice"]) {
        path = @"com.apple.preference.universalaccess?AX_FEATURE_PERSONALVOICE";
    } else {
        path = pane.length ? [@"com.apple.preference.security?" stringByAppendingString:pane]
                           : @"com.apple.preference.security";
    }
    return [NSURL URLWithString:[@"x-apple.systempreferences:" stringByAppendingString:path]];
}

static BOOL CanDrag(MPGPermission kind) {
    switch (kind) {
    case MPGScreenRecording:
#ifdef MPG_ACCESSIBILITY
    case MPGAccessibility:
#endif
#ifdef MPG_SETTINGS
    case MPGInputMonitoring:
    case MPGFullDiskAccess:
#endif
        return YES;
    default: return NO;
    }
}

static NSString *UsageKey(MPGPermission kind) {
    switch (kind) {
#ifdef MPG_SETTINGS
    case MPGAutomation: return @"NSAppleEventsUsageDescription";
#endif
#ifdef MPG_CAMERA
    case MPGCamera: return @"NSCameraUsageDescription";
#endif
#ifdef MPG_MICROPHONE
    case MPGMicrophone: return @"NSMicrophoneUsageDescription";
#endif
#ifdef MPG_CONTACTS
    case MPGContacts: return @"NSContactsUsageDescription";
#endif
#ifdef MPG_PHOTOS
    case MPGPhotos: return @"NSPhotoLibraryUsageDescription";
    case MPGPhotosAddOnly: return @"NSPhotoLibraryAddUsageDescription";
#endif
#ifdef MPG_CALENDARS
    case MPGCalendars:
        if (@available(macOS 14, *)) return @"NSCalendarsFullAccessUsageDescription";
        return @"NSCalendarsUsageDescription";
    case MPGCalendarsWriteOnly: return @"NSCalendarsWriteOnlyUsageDescription";
#endif
#ifdef MPG_REMINDERS
    case MPGReminders:
        if (@available(macOS 14, *)) return @"NSRemindersFullAccessUsageDescription";
        return @"NSRemindersUsageDescription";
#endif
#ifdef MPG_SPEECH_RECOGNITION
    case MPGSpeechRecognition: return @"NSSpeechRecognitionUsageDescription";
#endif
#ifdef MPG_LOCATION
    case MPGLocation: return @"NSLocationUsageDescription";
#endif
#ifdef MPG_BLUETOOTH
    case MPGBluetooth: return @"NSBluetoothAlwaysUsageDescription";
#endif
#ifdef MPG_FOCUS
    case MPGFocus: return @"NSFocusStatusUsageDescription";
#endif
#ifdef MPG_MEDIA_LIBRARY
    case MPGMediaLibrary: return @"NSAppleMusicUsageDescription";
#endif
    default: return nil;
    }
}

static BOOL UsesPrompt(MPGPermission kind) {
    switch (kind) {
#ifdef MPG_SETTINGS
    case MPGAutomation: return NO; // Requires a specific target.
#endif
#ifdef MPG_NOTIFICATIONS
    case MPGNotifications: return YES;
#endif
#ifdef MPG_PERSONAL_VOICE
    case MPGPersonalVoice: return YES;
#endif
    default: return UsageKey(kind) != nil;
    }
}

static MPGState CheckHost(MPGPermission kind) {
    if (!AppURL() || !NSBundle.mainBundle.bundleIdentifier.length) return MPGInvalidHost;
    NSString *key = UsageKey(kind);
    if (key) {
        id value = [NSBundle.mainBundle objectForInfoDictionaryKey:key];
        if (![value isKindOfClass:NSString.class] ||
            ![value stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].length)
            return MPGMissingUsageDescription;
    }
    return MPGRequired;
}

#ifdef MPG_SETTINGS
MPGState MPGAutomationAccess(const char *targetBundleID, uint32_t eventClass, uint32_t eventID, int ask) {
    if (NSThread.isMainThread) return MPGWrongThread;
    if (!targetBundleID || !*targetBundleID || !eventClass || !eventID ||
        eventClass == typeWildCard || eventID == typeWildCard) return MPGInvalidTarget;
    @autoreleasepool {
        if (ask) {
            MPGState host = CheckHost(MPGAutomation);
            if (host != MPGRequired) return host;
        }
        AEAddressDesc target = {typeNull, NULL};
        if (AECreateDesc(typeApplicationBundleID, targetBundleID, strlen(targetBundleID), &target) != noErr)
            return MPGInvalidTarget;
        OSStatus result = AEDeterminePermissionToAutomateTarget(&target, eventClass, eventID, ask != 0);
        AEDisposeDesc(&target);
        switch (result) {
        case noErr: return MPGGranted;
        case errAEEventWouldRequireUserConsent: return MPGRequired;
        case errAEEventNotPermitted: return MPGDenied;
        case procNotFound: return MPGInvalidTarget;
        default: return MPGRequestFailed;
        }
    }
}
#endif

// Only touched on the main thread. Never block AppKit waiting for a system sheet.
// Re-read the framework's actual status after completion, not the user's click.
@interface MPGRequestToken : NSObject
@property(nonatomic, strong) id owner;
@property(nonatomic) BOOL failed;
@property(nonatomic) BOOL finished;
@property(nonatomic) NSTimeInterval expires;
@end
@implementation MPGRequestToken
@end
static MPGRequestToken *pending[UINT8_MAX + 1];

static __attribute__((unused)) void Finish(MPGRequestToken *token, NSError *error) {
    dispatch_async(dispatch_get_main_queue(), ^{
        token.failed = error != nil;
        token.finished = YES;
        token.owner = nil;
    });
}

#ifdef MPG_NOTIFICATIONS
// UNUserNotificationCenter has no synchronous read. Deliver each result once.
static MPGState notificationResult;
static MPGRequestToken *notificationRead;

static MPGState NotificationState(void) {
    if (!AppURL() || !NSBundle.mainBundle.bundleIdentifier.length) return MPGInvalidHost;
    NSTimeInterval now = NSProcessInfo.processInfo.systemUptime;
    if (notificationRead) {
        MPGRequestToken *read = notificationRead;
        if (now < read.expires && !read.finished) return MPGRequesting;
        notificationRead = nil;
        if (!read.finished) return MPGRequestFailed;
        if (now < read.expires) return notificationResult;
    }
    MPGRequestToken *read = [MPGRequestToken new];
    notificationRead = read;
    read.expires = now + 15;
    [UNUserNotificationCenter.currentNotificationCenter getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings *settings) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (read != notificationRead) return;
            switch (settings.authorizationStatus) {
            case UNAuthorizationStatusNotDetermined: notificationResult = MPGRequired; break;
            case UNAuthorizationStatusDenied: notificationResult = MPGDenied; break;
            case UNAuthorizationStatusAuthorized: notificationResult = MPGGranted; break;
            case UNAuthorizationStatusProvisional: notificationResult = MPGLimited; break;
            default: notificationResult = MPGUnsupported; break;
            }
            read.expires = NSProcessInfo.processInfo.systemUptime + 5;
            read.finished = YES;
        });
    }];
    return MPGRequesting;
}
#endif

// Framework enum values are not interchangeable (e.g. Speech reverses denied
// and restricted). Map the named constants, including partial access.
#define MPG_STATUS(value, prefix) \
    switch (value) { \
    case prefix##NotDetermined: return MPGRequired; \
    case prefix##Restricted: return MPGRestricted; \
    case prefix##Denied: return MPGDenied; \
    case prefix##Authorized: return MPGGranted; \
    default: return MPGUnsupported; \
    }

static MPGState Authorization(MPGPermission kind) {
    switch (kind) {
    case MPGScreenRecording:
        return CGPreflightScreenCaptureAccess() ? MPGGranted : MPGRequired;
#ifdef MPG_ACCESSIBILITY
    case MPGAccessibility: return AXIsProcessTrusted() ? MPGGranted : MPGRequired;
#endif
#ifdef MPG_SETTINGS
    case MPGInputMonitoring: return CGPreflightListenEventAccess() ? MPGGranted : MPGRequired;
#endif
#ifdef MPG_CAMERA
    case MPGCamera:
        MPG_STATUS([AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeVideo], AVAuthorizationStatus)
#endif
#ifdef MPG_MICROPHONE
    case MPGMicrophone:
        MPG_STATUS([AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeAudio], AVAuthorizationStatus)
#endif
#ifdef MPG_CONTACTS
    case MPGContacts: {
        CNAuthorizationStatus status = [CNContactStore authorizationStatusForEntityType:CNEntityTypeContacts];
        MPG_STATUS(status, CNAuthorizationStatus)
    }
#endif
#ifdef MPG_PHOTOS
    case MPGPhotos:
    case MPGPhotosAddOnly: {
        if (@available(macOS 11, *)) {
            PHAccessLevel level = kind == MPGPhotos ? PHAccessLevelReadWrite : PHAccessLevelAddOnly;
            PHAuthorizationStatus status = [PHPhotoLibrary authorizationStatusForAccessLevel:level];
            if (status == PHAuthorizationStatusLimited) return MPGLimited;
            MPG_STATUS(status, PHAuthorizationStatus)
        }
        return MPGUnsupported;
    }
#endif
#if defined(MPG_CALENDARS) || defined(MPG_REMINDERS)
#ifdef MPG_CALENDARS
    case MPGCalendars:
    case MPGCalendarsWriteOnly:
#endif
#ifdef MPG_REMINDERS
    case MPGReminders:
#endif
    {
        EKEntityType type = EKEntityTypeReminder;
#ifdef MPG_CALENDARS
        if (kind == MPGCalendars || kind == MPGCalendarsWriteOnly) type = EKEntityTypeEvent;
#endif
        EKAuthorizationStatus status = [EKEventStore authorizationStatusForEntityType:type];
        if (@available(macOS 14, *)) {
#ifdef MPG_CALENDARS
            if (type == EKEntityTypeEvent && status == EKAuthorizationStatusWriteOnly)
                return kind == MPGCalendarsWriteOnly ? MPGGranted : MPGLimited;
#endif
            if (status == EKAuthorizationStatusFullAccess) return MPGGranted;
        } else {
#ifdef MPG_CALENDARS
            if (kind == MPGCalendarsWriteOnly) return MPGUnsupported;
#endif
            if (status == EKAuthorizationStatusAuthorized) return MPGGranted;
        }
        if (status == EKAuthorizationStatusDenied) return MPGDenied;
        if (status == EKAuthorizationStatusRestricted) return MPGRestricted;
        return status == EKAuthorizationStatusNotDetermined ? MPGRequired : MPGUnsupported;
    }
#endif
#ifdef MPG_SPEECH_RECOGNITION
    case MPGSpeechRecognition:
        MPG_STATUS(SFSpeechRecognizer.authorizationStatus, SFSpeechRecognizerAuthorizationStatus)
#endif
#ifdef MPG_LOCATION
    case MPGLocation:
        if (@available(macOS 11, *)) {
            if (!locationManager) locationManager = [CLLocationManager new];
            MPG_STATUS(locationManager.authorizationStatus, kCLAuthorizationStatus)
        }
        return MPGUnsupported;
#endif
#ifdef MPG_BLUETOOTH
    case MPGBluetooth:
        switch (CBManager.authorization) {
        case CBManagerAuthorizationAllowedAlways: return MPGGranted;
        case CBManagerAuthorizationNotDetermined: return MPGRequired;
        case CBManagerAuthorizationDenied: return MPGDenied;
        case CBManagerAuthorizationRestricted: return MPGRestricted;
        default: return MPGUnsupported;
        }
#endif
#ifdef MPG_NOTIFICATIONS
    case MPGNotifications: return NotificationState();
#endif
#ifdef MPG_FOCUS
    case MPGFocus:
        if (@available(macOS 12, *)) {
            MPG_STATUS(INFocusStatusCenter.defaultCenter.authorizationStatus, INFocusStatusAuthorizationStatus)
        }
        return MPGUnsupported;
#endif
#ifdef MPG_MEDIA_LIBRARY
    case MPGMediaLibrary:
        if (@available(macOS 11, *)) {
            MPG_STATUS(SKCloudServiceController.authorizationStatus, SKCloudServiceAuthorizationStatus)
        }
        return MPGUnsupported;
#endif
#ifdef MPG_PERSONAL_VOICE
    case MPGPersonalVoice:
        if (@available(macOS 14, *)) {
            switch (AVSpeechSynthesizer.personalVoiceAuthorizationStatus) {
            case AVSpeechSynthesisPersonalVoiceAuthorizationStatusAuthorized: return MPGGranted;
            case AVSpeechSynthesisPersonalVoiceAuthorizationStatusNotDetermined: return MPGRequired;
            case AVSpeechSynthesisPersonalVoiceAuthorizationStatusDenied: return MPGDenied;
            default: return MPGUnsupported;
            }
        }
        return MPGUnsupported;
#endif
    default:
        return SettingsPane(kind) ? MPGManual : MPGUnsupported;
    }
}
#undef MPG_STATUS

static MPGState StartPrompt(MPGPermission kind) {
    MPGRequestToken *token = [MPGRequestToken new];
    token.expires = NSProcessInfo.processInfo.systemUptime + 180;
    switch (kind) {
#ifdef MPG_CAMERA
    case MPGCamera: {
        [AVCaptureDevice requestAccessForMediaType:AVMediaTypeVideo completionHandler:^(__unused BOOL granted) {
            Finish(token, nil);
        }];
        break;
    }
#endif
#ifdef MPG_MICROPHONE
    case MPGMicrophone: {
        [AVCaptureDevice requestAccessForMediaType:AVMediaTypeAudio completionHandler:^(__unused BOOL granted) {
            Finish(token, nil);
        }];
        break;
    }
#endif
#ifdef MPG_CONTACTS
    case MPGContacts: {
        CNContactStore *store = [CNContactStore new];
        token.owner = store;
        [store requestAccessForEntityType:CNEntityTypeContacts completionHandler:^(__unused BOOL granted, NSError *error) {
            Finish(token, error);
        }];
        break;
    }
#endif
#ifdef MPG_PHOTOS
    case MPGPhotos:
    case MPGPhotosAddOnly: {
        if (@available(macOS 11, *)) {
            [PHPhotoLibrary requestAuthorizationForAccessLevel:kind == MPGPhotos ? PHAccessLevelReadWrite : PHAccessLevelAddOnly
                handler:^(PHAuthorizationStatus __unused status) { Finish(token, nil); }];
        } else return MPGUnsupported;
        break;
    }
#endif
#if defined(MPG_CALENDARS) || defined(MPG_REMINDERS)
#ifdef MPG_CALENDARS
    case MPGCalendars:
    case MPGCalendarsWriteOnly:
#endif
#ifdef MPG_REMINDERS
    case MPGReminders:
#endif
    {
        EKEventStore *store = [EKEventStore new];
        token.owner = store;
        EKEventStoreRequestAccessCompletionHandler done = ^(__unused BOOL granted, NSError *error) { Finish(token, error); };
        if (@available(macOS 14, *)) {
#ifdef MPG_CALENDARS
            if (kind == MPGCalendars) [store requestFullAccessToEventsWithCompletion:done];
            if (kind == MPGCalendarsWriteOnly) [store requestWriteOnlyAccessToEventsWithCompletion:done];
#endif
#ifdef MPG_REMINDERS
            if (kind == MPGReminders) [store requestFullAccessToRemindersWithCompletion:done];
#endif
        } else {
            EKEntityType type = EKEntityTypeReminder;
#ifdef MPG_CALENDARS
            if (kind == MPGCalendars) type = EKEntityTypeEvent;
#endif
            [store requestAccessToEntityType:type completion:done];
        }
        break;
    }
#endif
#ifdef MPG_SPEECH_RECOGNITION
    case MPGSpeechRecognition: {
        [SFSpeechRecognizer requestAuthorization:^(SFSpeechRecognizerAuthorizationStatus __unused status) { Finish(token, nil); }];
        break;
    }
#endif
#ifdef MPG_LOCATION
    case MPGLocation: {
        if (@available(macOS 11, *)) [locationManager requestWhenInUseAuthorization];
        else return MPGUnsupported;
        break;
    }
#endif
#ifdef MPG_BLUETOOTH
    case MPGBluetooth: {
        static MPGBluetoothDelegate *delegate;
        if (!delegate) delegate = [MPGBluetoothDelegate new];
        token.owner = [[CBCentralManager alloc] initWithDelegate:delegate queue:dispatch_get_main_queue()
            options:@{CBCentralManagerOptionShowPowerAlertKey:@NO}];
        break;
    }
#endif
#ifdef MPG_NOTIFICATIONS
    case MPGNotifications: {
        notificationRead = nil;
        [UNUserNotificationCenter.currentNotificationCenter requestAuthorizationWithOptions:
            UNAuthorizationOptionAlert | UNAuthorizationOptionBadge | UNAuthorizationOptionSound
            completionHandler:^(__unused BOOL granted, NSError *error) { Finish(token, error); }];
        break;
    }
#endif
#ifdef MPG_FOCUS
    case MPGFocus: {
        if (@available(macOS 12, *)) {
            [INFocusStatusCenter.defaultCenter requestAuthorizationWithCompletionHandler:^(INFocusStatusAuthorizationStatus __unused status) {
                Finish(token, nil);
            }];
        } else return MPGUnsupported;
        break;
    }
#endif
#ifdef MPG_MEDIA_LIBRARY
    case MPGMediaLibrary: {
        if (@available(macOS 11, *)) {
            [SKCloudServiceController requestAuthorization:^(SKCloudServiceAuthorizationStatus __unused status) { Finish(token, nil); }];
        } else return MPGUnsupported;
        break;
    }
#endif
#ifdef MPG_PERSONAL_VOICE
    case MPGPersonalVoice: {
        if (@available(macOS 14, *)) {
            [AVSpeechSynthesizer requestPersonalVoiceAuthorizationWithCompletionHandler:^(AVSpeechSynthesisPersonalVoiceAuthorizationStatus __unused status) {
                Finish(token, nil);
            }];
        } else return MPGUnsupported;
        break;
    }
#endif
    default: return MPGUnsupported;
    }
    pending[kind] = token;
    // Release retained framework managers even if the host stops polling.
    __weak MPGRequestToken *weakToken = token;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 180 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        weakToken.owner = nil;
    });
    return MPGRequesting;
}
#ifdef MPG_MEDIA_LIBRARY
#pragma clang diagnostic pop
#endif
