package com.limelight;

import android.content.Context;
import android.view.LayoutInflater;

import androidx.test.core.app.ApplicationProvider;

import org.junit.BeforeClass;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.annotation.Config;

import java.lang.reflect.Field;
import java.lang.reflect.Modifier;
import java.util.ArrayList;
import java.util.List;

import static org.junit.Assert.assertTrue;

@Config(sdk = {33})
@RunWith(RobolectricTestRunner.class)
public class LayoutInflationTest {
    @BeforeClass
    public static void suppressInvalidIdLogs() {
        TestLogSuppressor.install();
    }

    @Test
    public void allLayoutsInflateSuccessfully() throws IllegalAccessException {
        Context base = ApplicationProvider.getApplicationContext();
        // artemis-lts: the app's own theme: some layouts use Material components, which reject a plain AppCompat theme
        Context context = new androidx.appcompat.view.ContextThemeWrapper(base, R.style.AppTheme);
        // artemis-lts: try every layout before failing, so one run reports all broken ones
        List<String> failures = new ArrayList<>();
        for (int layoutId : getAllLayoutResourceIds()) {
            try {
                try {
                    LayoutInflater.from(context).inflate(layoutId, null);
                } catch (android.view.InflateException e) {
                    // Retry with a dummy FrameLayout for <merge> root layouts
                    android.widget.FrameLayout dummyRoot = new android.widget.FrameLayout(context);
                    LayoutInflater.from(context).inflate(layoutId, dummyRoot, true);
                }
            } catch (Throwable t) {
                Throwable cause = t;
                while (cause.getCause() != null) {
                    cause = cause.getCause();
                }
                failures.add(context.getResources().getResourceEntryName(layoutId) + ": " + cause);
            }
        }
        assertTrue("Layouts failed to inflate:\n" + String.join("\n", failures), failures.isEmpty());
    }

    private static int[] getAllLayoutResourceIds() throws IllegalAccessException {
        Field[] fields = com.limelight.R.layout.class.getFields();
        int[] ids = new int[fields.length];
        int idx = 0;
        for (Field f : fields) {
            if (Modifier.isStatic(f.getModifiers()) && f.getType() == int.class) {
                ids[idx++] = f.getInt(null);
            }
        }
        // Trim array if necessary
        if (idx != ids.length) {
            int[] trimmed = new int[idx];
            System.arraycopy(ids, 0, trimmed, 0, idx);
            return trimmed;
        }
        return ids;
    }
}