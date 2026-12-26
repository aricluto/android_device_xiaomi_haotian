/*
 * Copyright (C) 2026 The LineageOS Project
 *
 * SPDX-License-Identifier: Apache-2.0
 */

package org.xiaomi.haotian.touch;

import android.app.ActivityTaskManager;
import android.app.Service;
import android.app.TaskStackListener;
import android.content.BroadcastReceiver;
import android.content.ContentResolver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.database.ContentObserver;
import android.net.Uri;
import android.os.Handler;
import android.os.IBinder;
import android.os.Looper;
import android.os.PowerManager;
import android.os.RemoteException;
import android.os.UserHandle;
import android.provider.Settings;
import android.text.TextUtils;
import android.util.ArrayMap;
import android.util.Log;

/** Applies haotian-specific touch sampling and wake-gesture policy through Xiaomi TouchFeature. */
public final class TouchControlService extends Service {
    private static final String TAG = "HaotianTouchControl";

    private static final String SETTING_SAMPLING_MODE =
            "haotian_touch_sampling_rate_mode";
    private static final String SETTING_FIXED_RATE =
            "haotian_touch_sampling_rate_fixed";
    private static final String SETTING_APP_RATES =
            "haotian_touch_sampling_rate_app_config";
    private static final String SETTING_WATER_PROTECTION =
            "haotian_touch_water_protection";

    private static final int SAMPLING_MODE_AUTOMATIC = 0;
    private static final int SAMPLING_MODE_FIXED = 1;
    private static final int RATE_NORMAL = 135;
    private static final int RATE_HIGH = 240;
    private static final int RATE_MAXIMUM = 300;
    private static final int DEFAULT_RATE = RATE_HIGH;

    // Xiaomi's THP HAL report-rate command. The Synaptics driver accepts the rate in hertz.
    private static final int TOUCH_MODE_THP_REPORT_RATE = 1011;
    // Xiaomi kernel DATA_MODE_14 / Touch_Doubletap_Mode.
    private static final int TOUCH_MODE_DOUBLE_TAP = 14;
    // Xiaomi TouchFeature water-mistouch protection (glove mode is owned by Sm8750Parts).
    private static final int TOUCH_MODE_WATER_PROTECTION = 100;
    private static final int WATER_DISABLED = 0;
    private static final int WATER_ENABLED = 1;

    private static final long RETRY_DELAY_MS = 2000;
    private static final int BOOT_RETRY_COUNT = 20;
    private static final int EVENT_RETRY_COUNT = 3;
    private static final int USER_ALL = UserHandle.USER_ALL;

    private final Handler mHandler = new Handler(Looper.getMainLooper());
    private final TouchFeatureClient mTouchFeatureClient = new TouchFeatureClient();
    private final ArrayMap<String, Integer> mAppRates = new ArrayMap<>();

    private PowerManager mPowerManager;
    private int mLastAppliedRate = -1;
    private int mLastDoubleTapValue = -1;
    private int mLastWaterProtectionValue = -1;
    private int mRemainingRetries;
    private boolean mForceApply;
    private boolean mDoubleTapOnly;
    private boolean mTaskStackRegistered;
    private Uri mAppRatesUri;

    private final Runnable mTaskStackRunnable = () -> requestApply(false, EVENT_RETRY_COUNT, false);

    private final Runnable mApplyRunnable = new Runnable() {
        @Override
        public void run() {
            final boolean doubleTapOnly = mDoubleTapOnly;
            final boolean doubleTapSuccess = applyDoubleTapWake(mForceApply);
            final boolean samplingRateSuccess =
                    doubleTapOnly || applySamplingRate(mForceApply);
            final boolean environmentalSuccess =
                    doubleTapOnly || applyEnvironmentalAdaptation(mForceApply);
            mForceApply = false;
            if (doubleTapSuccess && samplingRateSuccess && environmentalSuccess) {
                mDoubleTapOnly = false;
                mRemainingRetries = 0;
            } else if (mRemainingRetries > 0) {
                mRemainingRetries--;
                mHandler.postDelayed(this, RETRY_DELAY_MS);
            }
        }
    };

    private final ContentObserver mSettingsObserver = new ContentObserver(mHandler) {
        @Override
        public void onChange(boolean selfChange, Uri uri) {
            if (uri == null || mAppRatesUri.equals(uri)) {
                readAppRates();
            }
            requestApply(false, EVENT_RETRY_COUNT, false);
        }
    };

    private final BroadcastReceiver mStateReceiver = new BroadcastReceiver() {
        @Override
        public void onReceive(Context context, Intent intent) {
            if (intent == null) return;

            final String action = intent.getAction();
            if (Intent.ACTION_USER_SWITCHED.equals(action)) {
                readAppRates();
                requestApply(true, EVENT_RETRY_COUNT, false);
            } else if (Intent.ACTION_SCREEN_ON.equals(action)
                    || Intent.ACTION_USER_UNLOCKED.equals(action)) {
                requestApply(true, EVENT_RETRY_COUNT, false);
            } else if (Intent.ACTION_SCREEN_OFF.equals(action)) {
                // Reassert the independent double-tap bit after doze/FOD state transitions.
                mLastDoubleTapValue = -1;
                requestApply(false, EVENT_RETRY_COUNT, true);
            }
        }
    };

    private final TaskStackListener mTaskStackListener = new TaskStackListener() {
        @Override
        public void onTaskStackChanged() {
            mHandler.removeCallbacks(mTaskStackRunnable);
            mHandler.post(mTaskStackRunnable);
        }
    };

    @Override
    public void onCreate() {
        super.onCreate();
        mPowerManager = getSystemService(PowerManager.class);
        mAppRatesUri = Settings.System.getUriFor(SETTING_APP_RATES);
        readAppRates();

        final IntentFilter filter = new IntentFilter();
        filter.addAction(Intent.ACTION_SCREEN_ON);
        filter.addAction(Intent.ACTION_SCREEN_OFF);
        filter.addAction(Intent.ACTION_USER_SWITCHED);
        filter.addAction(Intent.ACTION_USER_UNLOCKED);
        registerReceiver(mStateReceiver, filter, Context.RECEIVER_NOT_EXPORTED);

        registerSettingsObservers();
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        requestApply(true, BOOT_RETRY_COUNT, false);
        return START_STICKY;
    }

    @Override
    public void onDestroy() {
        mHandler.removeCallbacks(mTaskStackRunnable);
        mHandler.removeCallbacks(mApplyRunnable);
        getContentResolver().unregisterContentObserver(mSettingsObserver);
        updateTaskStackListener(false);
        try {
            unregisterReceiver(mStateReceiver);
        } catch (IllegalArgumentException e) {
            Log.w(TAG, "State receiver was already unregistered", e);
        }
        super.onDestroy();
    }

    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }

    private void registerSettingsObservers() {
        final ContentResolver resolver = getContentResolver();
        resolver.registerContentObserver(Settings.System.getUriFor(SETTING_SAMPLING_MODE),
                false, mSettingsObserver, USER_ALL);
        resolver.registerContentObserver(Settings.System.getUriFor(SETTING_FIXED_RATE),
                false, mSettingsObserver, USER_ALL);
        resolver.registerContentObserver(Settings.System.getUriFor(SETTING_APP_RATES),
                false, mSettingsObserver, USER_ALL);
        resolver.registerContentObserver(Settings.System.getUriFor(SETTING_WATER_PROTECTION),
                false, mSettingsObserver, USER_ALL);
        resolver.registerContentObserver(Settings.Secure.getUriFor(
                Settings.Secure.DOUBLE_TAP_TO_WAKE), false, mSettingsObserver, USER_ALL);
    }

    private void updateTaskStackListener(boolean shouldRegister) {
        if (shouldRegister == mTaskStackRegistered) return;
        try {
            if (shouldRegister) {
                ActivityTaskManager.getService().registerTaskStackListener(mTaskStackListener);
            } else {
                ActivityTaskManager.getService().unregisterTaskStackListener(mTaskStackListener);
            }
            mTaskStackRegistered = shouldRegister;
        } catch (RemoteException | SecurityException e) {
            Log.w(TAG, "Failed to update task-stack listener registration=" + shouldRegister, e);
        }
    }

    private void requestApply(boolean force, int retryCount, boolean doubleTapOnly) {
        mForceApply |= force;
        mDoubleTapOnly = doubleTapOnly && !mForceApply;
        if (!doubleTapOnly) {
            mDoubleTapOnly = false;
        }
        mRemainingRetries = Math.max(mRemainingRetries, retryCount);
        mHandler.removeCallbacks(mApplyRunnable);
        mHandler.post(mApplyRunnable);
    }

    private boolean applyDoubleTapWake(boolean force) {
        final int value = Settings.Secure.getIntForUser(getContentResolver(),
                Settings.Secure.DOUBLE_TAP_TO_WAKE, 0, UserHandle.USER_CURRENT) != 0 ? 1 : 0;
        if (!force && value == mLastDoubleTapValue) return true;

        if (!mTouchFeatureClient.setModeValue(TOUCH_MODE_DOUBLE_TAP, value)) return false;
        mLastDoubleTapValue = value;
        Log.i(TAG, "Applied double-tap wake=" + value);
        return true;
    }

    private boolean applySamplingRate(boolean force) {
        final int rate = getDesiredSamplingRate();
        // The panel driver rejects the report-rate command outside PWR_ON. SCREEN_ON will retry.
        if (mPowerManager != null && !mPowerManager.isInteractive()) return true;

        if (!force && rate == mLastAppliedRate) return true;

        if (!mTouchFeatureClient.setModeValue(TOUCH_MODE_THP_REPORT_RATE, rate)) return false;
        mLastAppliedRate = rate;
        Log.i(TAG, "Applied touch sampling rate=" + rate + " Hz");
        return true;
    }

    private boolean applyEnvironmentalAdaptation(boolean force) {
        final int waterValue = Settings.System.getIntForUser(getContentResolver(),
                SETTING_WATER_PROTECTION, 1, UserHandle.USER_CURRENT) != 0
                ? WATER_ENABLED : WATER_DISABLED;

        if (!force && waterValue == mLastWaterProtectionValue) return true;

        final boolean waterSuccess = mTouchFeatureClient.setModeValue(
                TOUCH_MODE_WATER_PROTECTION, waterValue);
        if (waterSuccess) {
            mLastWaterProtectionValue = waterValue;
            Log.i(TAG, "Applied water-mistouch protection=" + waterValue);
        }
        return waterSuccess;
    }

    private int getDesiredSamplingRate() {
        final int mode = Settings.System.getIntForUser(getContentResolver(),
                SETTING_SAMPLING_MODE, SAMPLING_MODE_AUTOMATIC, UserHandle.USER_CURRENT);
        if (mode == SAMPLING_MODE_FIXED) {
            updateTaskStackListener(false);
            return sanitizeRate(Settings.System.getIntForUser(getContentResolver(),
                    SETTING_FIXED_RATE, DEFAULT_RATE, UserHandle.USER_CURRENT));
        }

        final boolean hasPerAppRates = !mAppRates.isEmpty();
        updateTaskStackListener(hasPerAppRates);
        if (!hasPerAppRates) return DEFAULT_RATE;

        final String foregroundPackage = getForegroundPackage();
        if (TextUtils.isEmpty(foregroundPackage)) return DEFAULT_RATE;
        return mAppRates.getOrDefault(foregroundPackage, DEFAULT_RATE);
    }

    private String getForegroundPackage() {
        try {
            final ActivityTaskManager.RootTaskInfo task =
                    ActivityTaskManager.getService().getFocusedRootTaskInfo();
            return task != null && task.topActivity != null
                    ? task.topActivity.getPackageName() : null;
        } catch (RemoteException | SecurityException e) {
            Log.w(TAG, "Unable to query foreground package; using normal rate", e);
            return null;
        }
    }

    private void readAppRates() {
        mAppRates.clear();
        final String encoded = Settings.System.getStringForUser(getContentResolver(),
                SETTING_APP_RATES, UserHandle.USER_CURRENT);
        if (TextUtils.isEmpty(encoded)) return;

        for (String item : encoded.split(";")) {
            final String[] fields = item.split(",");
            if (fields.length != 2 || TextUtils.isEmpty(fields[0])) continue;
            try {
                final int rate = sanitizeRate(Integer.parseInt(fields[1]));
                if (rate != DEFAULT_RATE) mAppRates.put(fields[0], rate);
            } catch (NumberFormatException ignored) {
            }
        }
    }

    private static int sanitizeRate(int rate) {
        return rate == RATE_NORMAL || rate == RATE_HIGH || rate == RATE_MAXIMUM
                ? rate : DEFAULT_RATE;
    }
}
