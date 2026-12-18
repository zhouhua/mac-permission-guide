fn main() {
    if std::env::var("CARGO_CFG_TARGET_OS").as_deref() != Ok("macos") {
        return;
    }

    println!("cargo:rerun-if-changed=native/PermissionGuide.m");
    println!("cargo:rerun-if-changed=native/PermissionGuide.h");
    let mut build = cc::Build::new();
    build.file("native/PermissionGuide.m").flag("-fobjc-arc");
    if std::env::var_os("CARGO_FEATURE_ACCESSIBILITY").is_some() {
        build.define("MPG_ACCESSIBILITY", "1");
        println!("cargo:rustc-link-lib=framework=ApplicationServices");
    }
    if std::env::var_os("CARGO_FEATURE_INPUT_MONITORING").is_some() {
        build.define("MPG_INPUT_MONITORING", "1");
    }
    if std::env::var_os("CARGO_FEATURE_FULL_DISK_ACCESS").is_some() {
        build.define("MPG_FULL_DISK_ACCESS", "1");
    }
    build.compile("mac_permission_guide");
    for framework in ["AppKit", "CoreGraphics", "Foundation", "QuartzCore"] {
        println!("cargo:rustc-link-lib=framework={framework}");
    }
}
