package com.goalonwall.android;

import android.app.Activity;
import android.content.ContentResolver;
import android.content.Intent;
import android.net.Uri;
import android.os.Handler;
import android.os.Looper;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.PluginRegistry;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;

/**
 * Saves and opens a file wherever the person chooses, through Android's own file screen. That needs
 * no storage permission.
 *
 * <p>Fields are only touched on the main thread. Files are read and written off it, because the one
 * chosen may live in the cloud.
 */
class FilePicker implements PluginRegistry.ActivityResultListener {
    static final int SAVE = 0x60A1;
    static final int OPEN = 0x60A2;

    /** Thousands of calendars. Anything larger is some other file. */
    static final int MAX_BYTES = 5 * 1024 * 1024;

    private final Handler main = new Handler(Looper.getMainLooper());
    private Activity activity;
    private MethodChannel.Result pending;
    private byte[] toSave;

    void attach(Activity activity) {
        this.activity = activity;
    }

    void detach() {
        activity = null;
    }

    /** Answers a call whose file screen can no longer report back. */
    void cancel() {
        if (pending != null) pending.success(null);
        pending = null;
        toSave = null;
    }

    void save(byte[] bytes, String name, String mimeType, MethodChannel.Result result) {
        Intent intent =
                new Intent(Intent.ACTION_CREATE_DOCUMENT)
                        .addCategory(Intent.CATEGORY_OPENABLE)
                        .setType(mimeType)
                        .putExtra(Intent.EXTRA_TITLE, name);
        main.post(() -> show(intent, SAVE, bytes, result));
    }

    void open(MethodChannel.Result result) {
        // Any type: many file apps do not know what JSON is and would grey it out.
        Intent intent =
                new Intent(Intent.ACTION_OPEN_DOCUMENT)
                        .addCategory(Intent.CATEGORY_OPENABLE)
                        .setType("*/*");
        main.post(() -> show(intent, OPEN, null, result));
    }

    private void show(Intent intent, int request, byte[] bytes, MethodChannel.Result result) {
        if (activity == null || pending != null) {
            result.error("busy", "The file screen cannot be opened now.", null);
            return;
        }
        try {
            activity.startActivityForResult(intent, request);
            pending = result;
            toSave = bytes;
        } catch (RuntimeException e) {
            result.error("failed", e.getMessage(), null);
        }
    }

    @Override
    public boolean onActivityResult(int request, int code, Intent data) {
        if (request != SAVE && request != OPEN) return false;
        if (pending == null) return true;
        Uri uri = code == Activity.RESULT_OK && data != null ? data.getData() : null;
        if (uri == null || activity == null) {
            cancel();
            return true;
        }
        MethodChannel.Result result = pending;
        byte[] bytes = toSave;
        ContentResolver resolver = activity.getContentResolver();
        pending = null;
        toSave = null;
        new Thread(
                        () -> {
                            try {
                                Object answer;
                                if (request == SAVE) {
                                    write(resolver, uri, bytes);
                                    answer = true;
                                } else {
                                    answer = read(resolver, uri);
                                }
                                main.post(() -> result.success(answer));
                            } catch (IOException | RuntimeException e) {
                                main.post(() -> result.error("failed", e.getMessage(), null));
                            }
                        })
                .start();
        return true;
    }

    static void write(ContentResolver resolver, Uri uri, byte[] bytes) throws IOException {
        // "t" empties a longer file that is being replaced.
        try (OutputStream out = resolver.openOutputStream(uri, "wt")) {
            if (out == null) throw new IOException("The file could not be opened.");
            out.write(bytes);
        }
    }

    static byte[] read(ContentResolver resolver, Uri uri) throws IOException {
        try (InputStream in = resolver.openInputStream(uri)) {
            if (in == null) throw new IOException("The file could not be opened.");
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            byte[] buffer = new byte[8192];
            for (int n; (n = in.read(buffer)) != -1; ) {
                out.write(buffer, 0, n);
                if (out.size() > MAX_BYTES) throw new IOException("The file is too large.");
            }
            return out.toByteArray();
        }
    }
}
