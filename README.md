# Dark Mode Toggle (for Onyx Boox Palma / Android E-Ink)

A minimal, headless Android app that toggles Android's system-wide **Color Inversion** (`accessibility_display_inversion_enabled`) and exits immediately with zero UI flash and zero background services.

Designed to be mapped directly to the **Boox Palma Action / Smart Button** (*Launch App → Dark Mode Toggle*), giving you true white-on-black dark mode in third-party reading apps like Kindle and Libby while keeping your other two Action Button press gestures intact.

## Install & One-Time Setup

1. Install the APK over ADB:
   ```bash
   adb install -r dist/DarkModeToggle.apk
   ```
2. Grant `WRITE_SECURE_SETTINGS` once (persists across reboots):
   ```bash
   adb shell pm grant com.darkmodetoggle.app android.permission.WRITE_SECURE_SETTINGS
   ```
3. On your Boox Palma, go to **Settings → Smart/Action Button**, choose your preferred press type (single, double, or long press), and set it to **Open App → Dark Mode Toggle**.

## Building Locally (Debian Bookworm, Headless)

With `openjdk-17-jdk-headless`, `google-android-build-tools-33.0.0-installer`, and `google-android-platform-33-installer` installed via `apt`:

```bash
./build.sh
```

The signed APK is written to `dist/DarkModeToggle.apk`.

> **Note on upgrades:** `build.sh` generates a local signing keystore under `keystore/` (gitignored). Keep that keystore if you want to install future updates over an existing install without uninstalling first.
