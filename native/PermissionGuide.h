#pragma once
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#ifdef MPG_ALL_PERMISSIONS
#define MPG_ACCESSIBILITY 1
#define MPG_SETTINGS 1
#define MPG_CAMERA 1
#define MPG_MICROPHONE 1
#define MPG_CONTACTS 1
#define MPG_PHOTOS 1
#define MPG_CALENDARS 1
#define MPG_REMINDERS 1
#define MPG_SPEECH_RECOGNITION 1
#define MPG_LOCATION 1
#define MPG_BLUETOOTH 1
#define MPG_NOTIFICATIONS 1
#define MPG_FOCUS 1
#define MPG_MEDIA_LIBRARY 1
#define MPG_PERSONAL_VOICE 1
#endif

typedef enum : uint8_t {
    MPGScreenRecording = 0,
#ifdef MPG_ACCESSIBILITY
    MPGAccessibility = 1,
#endif
#ifdef MPG_SETTINGS
    MPGInputMonitoring = 2,
    MPGFullDiskAccess = 3,
    MPGFilesAndFolders = 4,
    MPGDocuments = 5,
    MPGDesktop = 6,
    MPGDownloads = 7,
    MPGNetworkVolumes = 8,
    MPGRemovableVolumes = 9,
    MPGAutomation = 10,
    MPGLocalNetwork = 11,
    MPGSystemAudio = 12,
    MPGHomeKit = 13,
    MPGAppManagement = 14,
    MPGDeveloperTools = 15,
    MPGMotion = 16,
    MPGPasskeys = 17,
    MPGRemoteDesktop = 18,
    MPGPasteboard = 19,
    MPGAppData = 20,
    MPGSensitiveContent = 21,
    MPGPrivacySecurity = 22,
    MPGLoginItems = 23,
#endif
#ifdef MPG_CAMERA
    MPGCamera = 24,
#endif
#ifdef MPG_MICROPHONE
    MPGMicrophone = 25,
#endif
#ifdef MPG_CONTACTS
    MPGContacts = 26,
#endif
#ifdef MPG_PHOTOS
    MPGPhotos = 27,
    MPGPhotosAddOnly = 28,
#endif
#ifdef MPG_CALENDARS
    MPGCalendars = 29,
    MPGCalendarsWriteOnly = 30,
#endif
#ifdef MPG_REMINDERS
    MPGReminders = 31,
#endif
#ifdef MPG_SPEECH_RECOGNITION
    MPGSpeechRecognition = 32,
#endif
#ifdef MPG_LOCATION
    MPGLocation = 33,
#endif
#ifdef MPG_BLUETOOTH
    MPGBluetooth = 34,
#endif
#ifdef MPG_NOTIFICATIONS
    MPGNotifications = 35,
#endif
#ifdef MPG_FOCUS
    MPGFocus = 36,
#endif
#ifdef MPG_MEDIA_LIBRARY
    MPGMediaLibrary = 37,
#endif
#ifdef MPG_PERSONAL_VOICE
    MPGPersonalVoice = 38,
#endif
} MPGPermission;

typedef enum : int32_t {
    MPGInvalidTarget = -6,
    MPGRequestFailed = -5,
    MPGInvalidHost = -4,
    MPGMissingUsageDescription = -3,
    MPGWrongThread = -2,
    MPGOpenFailed = -1,
    MPGUnsupported = 0,
    MPGRequired = 1,
    MPGGuiding = 2,
    MPGGranted = 3,
    MPGRequesting = 4,
    MPGDenied = 5,
    MPGRestricted = 6,
    MPGLimited = 7,
    MPGManual = 8, // No general public status API. Verify in the host.
} MPGState;

// Main thread only. Request and OpenSettings require an explicit user action.
// For async requests, poll MPGReadStatus while the result is MPGRequesting.
MPGState MPGRequest(MPGPermission permission);
MPGState MPGReadStatus(MPGPermission permission);
MPGState MPGOpenSettings(MPGPermission permission);
MPGState MPGDismiss(MPGPermission permission);

#ifdef MPG_SETTINGS
// Exception to the main-thread rule: Apple Events consent is blocking.
// Use a trusted running app and an exact event. No Apple event is sent.
MPGState MPGAutomationAccess(const char *targetBundleID, uint32_t eventClass, uint32_t eventID, int ask);
#endif

#ifdef __cplusplus
}
#endif
