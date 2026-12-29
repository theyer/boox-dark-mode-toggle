package com.darkmodetoggle.app;

import android.app.Activity;
import android.os.Bundle;
import android.provider.Settings;
import android.widget.Toast;

/**
 * Headless launcher activity that toggles Android's system-wide Color Inversion
 * ({@code accessibility_display_inversion_enabled}) and exits immediately without
 * displaying a UI or disturbing the foreground app.
 */
public final class ToggleActivity extends Activity {

    private static final String SETTING_KEY = "accessibility_display_inversion_enabled";

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        try {
            int current = Settings.Secure.getInt(getContentResolver(), SETTING_KEY, 0);
            int next = (current == 0) ? 1 : 0;
            Settings.Secure.putInt(getContentResolver(), SETTING_KEY, next);
        } catch (SecurityException e) {
            Toast.makeText(
                    this,
                    "Missing permission. Run via ADB:\n"
                            + "adb shell pm grant "
                            + getPackageName()
                            + " android.permission.WRITE_SECURE_SETTINGS",
                    Toast.LENGTH_LONG
            ).show();
        } finally {
            finish();
            overridePendingTransition(0, 0);
        }
    }
}
