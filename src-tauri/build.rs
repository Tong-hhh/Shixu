fn main() {
    #[cfg(target_os = "macos")]
    {
        use std::{env, path::PathBuf, process::Command};
        println!("cargo:rerun-if-changed=src/platform/macos/notifications.m");
        let obj = PathBuf::from(env::var_os("OUT_DIR").unwrap()).join("notifications.o");
        let arch = if env::var("CARGO_CFG_TARGET_ARCH").unwrap() == "aarch64" {
            "arm64"
        } else {
            "x86_64"
        };
        assert!(Command::new("clang")
            .args([
                "-arch",
                arch,
                "-mmacosx-version-min=14.0",
                "-fobjc-arc",
                "-fblocks",
                "-c",
                "src/platform/macos/notifications.m",
                "-o"
            ])
            .arg(&obj)
            .status()
            .unwrap()
            .success());
        println!("cargo:rustc-link-arg={}", obj.display());
        println!("cargo:rustc-link-lib=framework=UserNotifications");
        println!("cargo:rustc-link-lib=framework=Foundation");
    }
    tauri_build::build()
}
