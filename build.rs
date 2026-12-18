fn main() {
    if std::env::var("CARGO_CFG_TARGET_OS").as_deref() != Ok("macos") {
        return;
    }

    println!("cargo:rerun-if-changed=native/PermissionGuide.m");
    println!("cargo:rerun-if-changed=native/PermissionGuide.h");
    println!("cargo:rerun-if-changed=native/PermissionRequests.inc");
    let mut build = cc::Build::new();
    build.file("native/PermissionGuide.m").flag("-fobjc-arc");
    for (feature, framework) in [
        ("ACCESSIBILITY", "ApplicationServices"),
        ("SETTINGS", "CoreServices"),
        ("CAMERA", "AVFoundation"),
        ("MICROPHONE", "AVFoundation"),
        ("CONTACTS", "Contacts"),
        ("PHOTOS", "Photos"),
        ("CALENDARS", "EventKit"),
        ("REMINDERS", "EventKit"),
        ("SPEECH_RECOGNITION", "Speech"),
        ("LOCATION", "CoreLocation"),
        ("BLUETOOTH", "CoreBluetooth"),
        ("NOTIFICATIONS", "UserNotifications"),
        ("FOCUS", "Intents"),
        ("MEDIA_LIBRARY", "StoreKit"),
        ("PERSONAL_VOICE", "AVFAudio"),
    ] {
        if std::env::var_os(format!("CARGO_FEATURE_{feature}")).is_some() {
            build.define(format!("MPG_{feature}").as_str(), "1");
            println!("cargo:rustc-link-lib=framework={framework}");
        }
    }
    build.compile("mac_permission_guide");
    for framework in ["AppKit", "CoreGraphics", "Foundation", "QuartzCore"] {
        println!("cargo:rustc-link-lib=framework={framework}");
    }
}
