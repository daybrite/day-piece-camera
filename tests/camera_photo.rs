// Copyright © The Daybrite Project
// SPDX-License-Identifier: MPL-2.0

#![cfg(target_os = "macos")]

use std::{path::Path, process::Command};

#[test]
fn camera_jpeg_orientation_and_dimensions() {
    let test = Path::new(env!("CARGO_TARGET_TMPDIR")).join("camera-photo");
    assert!(
        Command::new("xcrun")
            .args([
                "swiftc",
                "platform/ios/swift/CameraPhoto.swift",
                "tests/photo/main.swift",
                "-o"
            ])
            .arg(&test)
            .status()
            .expect("compile the camera JPEG test")
            .success()
    );
    assert!(
        Command::new(test)
            .status()
            .expect("run the camera JPEG test")
            .success()
    );
}
