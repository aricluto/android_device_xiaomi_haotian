// SPDX-License-Identifier: Apache-2.0
package org.xiaomi.haotian.haptics;

import android.os.Bundle;
import android.os.SystemProperties;
import android.os.UserHandle;
import android.os.VibrationAttributes;
import android.os.VibrationEffect;
import android.os.Vibrator;
import android.os.VibratorManager;
import android.provider.Settings;
import android.widget.Toast;
import androidx.preference.ListPreference;
import androidx.preference.Preference;
import androidx.preference.SeekBarPreference;
import androidx.preference.SwitchPreferenceCompat;
import com.android.settingslib.widget.SettingsBasePreferenceFragment;

public final class HapticsSettingsFragment extends SettingsBasePreferenceFragment {
    private static final String STYLE = "persist.sys.haotian.haptics.style";
    private static final String ENHANCE = "persist.sys.haotian.haptics.enhance";
    private static final String STRENGTH = "persist.sys.haotian.haptics.strength";
    private static final int STRENGTH_MIN = 10;
    private static final int STRENGTH_MAX = 100;
    private static final int STRENGTH_DEFAULT = 100;
    private static final VibrationAttributes ATTRS = new VibrationAttributes.Builder()
            .setUsage(VibrationAttributes.USAGE_TOUCH).build();
    private Vibrator vibrator;
    private Preference touchDisabledNotice;
    private SeekBarPreference strength;
    private ListPreference style;
    private SwitchPreferenceCompat enhance;
    private Toast activeToast;

    @Override
    public void onCreatePreferences(Bundle state, String rootKey) {
        setPreferencesFromResource(R.xml.haptics_settings, rootKey);
        VibratorManager manager = requireContext().getSystemService(VibratorManager.class);
        vibrator = manager != null ? manager.getDefaultVibrator() : null;
        touchDisabledNotice = findPreference("touch_disabled_notice");
        strength = findPreference("strength");
        style = findPreference("style");
        enhance = findPreference("enhance");
        strength.setOnPreferenceChangeListener((preference, value) -> {
            int pct = Math.max(STRENGTH_MIN, Math.min(STRENGTH_MAX, ((Number) value).intValue()));
            if (!write(STRENGTH, Integer.toString(pct))) return false;
            strength.setSummary(getString(R.string.strength_summary, pct));
            preview("click");
            return true;
        });
        style.setSummaryProvider(ListPreference.SimpleSummaryProvider.getInstance());
        style.setOnPreferenceChangeListener((preference, value) -> {
            String selected = String.valueOf(value);
            if (!selected.equals("soft") && !selected.equals("balanced")
                    && !selected.equals("crisp")) return false;
            if (!write(STYLE, selected)) return false;
            preview("click");
            return true;
        });
        enhance.setOnPreferenceChangeListener((preference, value) -> {
            if (!write(ENHANCE, Boolean.TRUE.equals(value) ? "true" : "false")) return false;
            preview("tick");
            return true;
        });
        findPreference("reset").setOnPreferenceClickListener(preference -> {
            boolean ok = write(STYLE, "balanced");
            ok &= write(ENHANCE, "true");
            ok &= write(STRENGTH, Integer.toString(STRENGTH_DEFAULT));
            refresh();
            if (ok) {
                preview("click");
                showToast(R.string.reset_done);
            }
            return true;
        });
        for (String key : new String[]{"click", "heavy_click", "tick", "ramp", "waveform"}) {
            findPreference(key).setOnPreferenceClickListener(preference -> {
                preview(preference.getKey());
                return true;
            });
        }
    }

    @Override
    public void onResume() {
        super.onResume();
        refresh();
    }

    private void refresh() {
        int pct = Math.max(STRENGTH_MIN,
                Math.min(STRENGTH_MAX, SystemProperties.getInt(STRENGTH, STRENGTH_DEFAULT)));
        strength.setValue(pct);
        strength.setSummary(getString(R.string.strength_summary, pct));
        String selected = SystemProperties.get(STYLE, "balanced");
        style.setValue(style.findIndexOfValue(selected) >= 0 ? selected : "balanced");
        enhance.setChecked(SystemProperties.getBoolean(ENHANCE, true));
        boolean available = vibrator != null && vibrator.hasVibrator();
        boolean owner = UserHandle.myUserId() == UserHandle.USER_SYSTEM;
        boolean touchFeedbackEnabled = Settings.System.getInt(
                requireContext().getContentResolver(),
                Settings.System.HAPTIC_FEEDBACK_ENABLED, 1) != 0;
        if (touchDisabledNotice != null) {
            touchDisabledNotice.setVisible(available && !touchFeedbackEnabled);
        }
        strength.setEnabled(available && owner);
        style.setEnabled(available && owner);
        enhance.setEnabled(available && owner);
        findPreference("reset").setEnabled(available && owner);
        findPreference("scope").setSummary(owner ? R.string.scope_summary : R.string.owner_only);
        for (String key : new String[]{"click", "heavy_click", "tick", "ramp", "waveform"}) {
            findPreference(key).setEnabled(available);
        }
    }

    private boolean write(String property, String value) {
        if (UserHandle.myUserId() != UserHandle.USER_SYSTEM) return false;
        try {
            SystemProperties.set(property, value);
            return value.equals(SystemProperties.get(property));
        } catch (RuntimeException e) {
            showToast(R.string.write_failed);
            return false;
        }
    }

    private void showToast(int resId) {
        if (activeToast != null) {
            activeToast.cancel();
        }
        activeToast = Toast.makeText(requireContext(), resId, Toast.LENGTH_SHORT);
        activeToast.show();
    }

    private void preview(String key) {
        if (vibrator == null || !vibrator.hasVibrator()) return;
        vibrator.cancel();
        try {
            VibrationEffect effect;
            switch (key) {
                case "tick":
                    effect = vibrator.areAllPrimitivesSupported(VibrationEffect.Composition.PRIMITIVE_TICK)
                            ? VibrationEffect.startComposition().addPrimitive(
                                    VibrationEffect.Composition.PRIMITIVE_TICK, 0.4f).compose()
                            : VibrationEffect.createPredefined(VibrationEffect.EFFECT_TICK);
                    break;
                case "ramp":
                    if (!vibrator.areAllPrimitivesSupported(VibrationEffect.Composition.PRIMITIVE_LOW_TICK)) {
                        showToast(R.string.preview_failed);
                        return;
                    }
                    VibrationEffect.Composition composition = VibrationEffect.startComposition();
                    for (int i = 1; i <= 5; ++i) {
                        composition.addPrimitive(VibrationEffect.Composition.PRIMITIVE_LOW_TICK,
                                i / 5.0f, i == 1 ? 0 : 40);
                    }
                    effect = composition.compose();
                    break;
                case "waveform":
                    if (!vibrator.hasAmplitudeControl()) {
                        showToast(R.string.preview_failed);
                        return;
                    }
                    effect = VibrationEffect.createWaveform(
                            new long[]{100, 100, 100, 100, 100},
                            new int[]{40, 128, 255, 128, 40}, -1);
                    break;
                case "heavy_click":
                    effect = VibrationEffect.createPredefined(VibrationEffect.EFFECT_HEAVY_CLICK);
                    break;
                default:
                    effect = VibrationEffect.createPredefined(VibrationEffect.EFFECT_CLICK);
            }
            vibrator.vibrate(effect, ATTRS);
        } catch (RuntimeException e) {
            showToast(R.string.preview_failed);
        }
    }

    @Override
    public void onPause() {
        if (activeToast != null) {
            activeToast.cancel();
            activeToast = null;
        }
        if (vibrator != null) vibrator.cancel();
        super.onPause();
    }
}
