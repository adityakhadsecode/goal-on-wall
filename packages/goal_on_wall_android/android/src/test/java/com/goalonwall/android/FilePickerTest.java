package com.goalonwall.android;

import static org.junit.Assert.assertArrayEquals;
import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertNull;
import static org.junit.Assert.assertThrows;
import static org.junit.Assert.assertTrue;
import static org.robolectric.Shadows.shadowOf;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.os.Looper;
import io.flutter.plugin.common.MethodChannel;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import org.junit.Before;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.Robolectric;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.shadows.ShadowActivity;

@RunWith(RobolectricTestRunner.class)
public class FilePickerTest {
    private static final Uri FILE = Uri.parse("content://files/backup.json");
    private static final byte[] BYTES = {1, 2, 3};

    private final Activity activity = Robolectric.buildActivity(Activity.class).setup().get();
    private final FilePicker files = new FilePicker();
    private final Answer answer = new Answer();

    @Before
    public void attach() {
        files.attach(activity);
    }

    @Test
    public void savesWhereAsked() throws Exception {
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        shadowOf(activity.getContentResolver()).registerOutputStream(FILE, out);
        files.save(BYTES, "backup.json", "application/json", answer);
        Intent shown = shown(FilePicker.SAVE);
        assertEquals(Intent.ACTION_CREATE_DOCUMENT, shown.getAction());
        assertEquals("backup.json", shown.getStringExtra(Intent.EXTRA_TITLE));

        files.onActivityResult(FilePicker.SAVE, Activity.RESULT_OK, new Intent().setData(FILE));
        answer.await();
        assertEquals(true, answer.value);
        assertArrayEquals(BYTES, out.toByteArray());
    }

    @Test
    public void opensWhatIsChosen() throws Exception {
        shadowOf(activity.getContentResolver())
                .registerInputStream(FILE, new ByteArrayInputStream(BYTES));
        files.open(answer);
        assertEquals(Intent.ACTION_OPEN_DOCUMENT, shown(FilePicker.OPEN).getAction());

        files.onActivityResult(FilePicker.OPEN, Activity.RESULT_OK, new Intent().setData(FILE));
        answer.await();
        assertArrayEquals(BYTES, (byte[]) answer.value);
    }

    @Test
    public void backingOutAnswersNothingAndAllowsAnotherTry() {
        files.open(answer);
        shown(FilePicker.OPEN);
        files.onActivityResult(FilePicker.OPEN, Activity.RESULT_CANCELED, null);
        assertTrue(answer.done);
        assertNull(answer.error);
        assertNull(answer.value);

        files.open(new Answer());
        shown(FilePicker.OPEN);
    }

    @Test
    public void refusesWithoutAScreenToShowItOn() {
        files.detach();
        files.open(answer);
        shadowOf(Looper.getMainLooper()).idle();
        assertEquals("busy", answer.error);
    }

    @Test
    public void refusesHugeFiles() {
        shadowOf(activity.getContentResolver())
                .registerInputStream(
                        FILE, new ByteArrayInputStream(new byte[FilePicker.MAX_BYTES + 1]));
        assertThrows(
                IOException.class, () -> FilePicker.read(activity.getContentResolver(), FILE));
    }

    private Intent shown(int request) {
        shadowOf(Looper.getMainLooper()).idle();
        ShadowActivity.IntentForResult next = shadowOf(activity).getNextStartedActivityForResult();
        assertEquals(request, next.requestCode);
        return next.intent;
    }

    private static class Answer implements MethodChannel.Result {
        boolean done;
        Object value;
        String error;

        @Override
        public void success(Object result) {
            done = true;
            value = result;
        }

        @Override
        public void error(String code, String message, Object details) {
            done = true;
            error = code;
        }

        @Override
        public void notImplemented() {
            done = true;
        }

        /** The file is handled on another thread, which answers on this one. */
        void await() throws InterruptedException {
            for (int i = 0; i < 100 && !done; i++) {
                Thread.sleep(20);
                shadowOf(Looper.getMainLooper()).idle();
            }
            assertTrue(done);
        }
    }
}
