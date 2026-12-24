# Android 1.2.0 validation

This change requests a full GitHub Actions validation of the current 1.2.0 source after correcting the runtime texture-filter assignment and aligning the APK version-code assertion with Android version code 7.

The release is not considered ready until the Godot runtime smoke test, Android export, APK signature verification and embedded package/version metadata checks all pass on this exact pull-request revision.
