# Dark Mode Toggle (for Boox Palma & Android E-Ink)

A tiny (~16 KB), headless Android app that toggles Android's system-wide **Color Inversion** (`accessibility_display_inversion_enabled`) and exits immediately—no UI flash, no background services, no battery drain.

It is designed to be mapped directly to the **Boox Palma Action / Smart Button** (*Open App → Dark Mode Toggle*), giving you instant, high-contrast white-on-black reading in third-party apps like **Kindle** and **Libby** while keeping your other two Action Button press gestures intact.

---

## Why This Exists

- On devices like the **Boox Palma 3**, even the lowest non-zero frontlight tick (`1/32`) can feel overly bright in a pitch-black room, and the hardware/kernel floor cannot be lowered further from userspace.
- Switching to a dark background dramatically cuts reflected frontlight, **but** built-in dark modes in apps like **Kindle** and **Libby** render soft light-gray text (designed for OLED phones), which looks dim and low-contrast on E-Ink.
- Leaving Kindle and Libby in **Light Mode** (`#000000` black text on `#FFFFFF` white) and flipping Android's system-wide **Color Inversion** turns the screen into crisp **`#FFFFFF` pure white text on `#000000` black**—and Boox hides Android's Color Inversion toggle from its stock Settings UI.

---

## Install & One-Time Setup

### 1. Download the APK
Download `DarkModeToggle.apk` from the [latest GitHub Release](https://github.com/theyer/boox-dark-mode-toggle/releases/latest) (or build it yourself below).

### 2. Enable USB Debugging on Your Boox Device
On your Boox device, enable **USB Debug Mode** (typically under **Settings → System Settings** or **Apps → App Management → USB Debug Mode**), then plug it into your computer via USB and tap **Allow** on the debugging prompt.

### 3. Install & Grant `WRITE_SECURE_SETTINGS` (One-Time)
Android requires a one-time ADB permission grant so the app can toggle `accessibility_display_inversion_enabled` without root. This grant persists across reboots (and across upgrades signed with the same key):

```bash
adb install -r DarkModeToggle.apk
adb shell pm grant com.darkmodetoggle.app android.permission.WRITE_SECURE_SETTINGS
```

### 4. Map It to Your Action / Smart Button
1. On your Boox Palma, open **Settings → Action / Smart Button**.
2. Choose whichever press gesture you want (**Single press**, **Double press**, or **Long press**).
3. Select **Open App → Dark Mode Toggle**.

### 5. Reading in Dark Mode
Leave **Kindle** and **Libby** in **Light Mode**, then press your Action Button whenever you want to flip between standard black-on-white and crisp white-on-black.

---

## E-Ink Tips & Caveats

- **Ghosting:** Dark backgrounds on E-Ink show slightly more ghosting than light backgrounds. Setting Kindle/Libby's Boox E-Ink Center refresh mode to **Regal** or **HD** (or keeping a separate Action Button press mapped to **Full Refresh**) keeps pages crisp.
- **Images & covers:** Because this uses Android's system-wide Color Inversion, illustrations and book covers will also invert while active.
- **Uninstalling / revoking:** Uninstalling the app normally removes everything cleanly. If you disable inversion first (or run `adb shell settings put secure accessibility_display_inversion_enabled 0`), your screen immediately returns to normal.

---

## Privacy & Security

- **Zero network access** (no `INTERNET` permission).
- **Zero background services or Accessibility Services**—the process only runs for a few milliseconds when you press the button and immediately calls `finish()`.
- **Single permission:** `android.permission.WRITE_SECURE_SETTINGS`, used solely to flip `accessibility_display_inversion_enabled` between `0` and `1`.
- The entire runtime logic is ~35 lines in [`ToggleActivity.java`](app/src/main/java/com/darkmodetoggle/app/ToggleActivity.java).

---

## Building Locally (Headless Linux)

Requires JDK 17 and Android SDK `build-tools` + `platform` (for example on Debian Bookworm with `contrib`/`non-free` enabled):

```bash
sudo apt-get install openjdk-17-jdk-headless google-android-build-tools-33.0.0-installer google-android-platform-33-installer
./build.sh
```

The signed APK is written to `dist/DarkModeToggle.apk`.

### Consistent Signing Key (for Seamless Upgrades)
Android requires APK updates (`adb install -r`) to be signed with the same certificate as the installed app; otherwise you must uninstall, reinstall, and re-run `pm grant`.

- Locally, `./build.sh` creates and reuses `keystore/darkmodetoggle.keystore` (gitignored).
- In GitHub Actions, [`.github/workflows/build.yml`](.github/workflows/build.yml) supports optional repository secrets (`KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`) so tagged Releases share the same signing certificate.

---

## License

[MIT](LICENSE)
