package com.goalonwall.android;

import android.app.WallpaperManager;
import android.appwidget.AppWidgetManager;
import android.content.ComponentName;
import android.content.Context;
import android.os.Build;
import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.embedding.engine.plugins.activity.ActivityAware;
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding;
import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.StandardMethodCodec;
import java.io.ByteArrayInputStream;
import java.io.IOException;

/** Sets the wallpaper, feeds the home-screen widget, and saves and opens backups. */
public class GoalOnWallPlugin
        implements FlutterPlugin, ActivityAware, MethodChannel.MethodCallHandler {
    private final FilePicker files = new FilePicker();
    private ActivityPluginBinding activity;
    private Context context;
    private MethodChannel channel;

    @Override
    public void onAttachedToEngine(FlutterPluginBinding binding) {
        context = binding.getApplicationContext();
        // Decoding a screen-sized image takes long enough to drop frames, so
        // calls are handled off the main thread.
        BinaryMessenger messenger = binding.getBinaryMessenger();
        channel =
                new MethodChannel(
                        messenger,
                        "goal_on_wall/android",
                        StandardMethodCodec.INSTANCE,
                        messenger.makeBackgroundTaskQueue());
        channel.setMethodCallHandler(this);
    }

    @Override
    public void onDetachedFromEngine(FlutterPluginBinding binding) {
        channel.setMethodCallHandler(null);
    }

    @Override
    public void onAttachedToActivity(ActivityPluginBinding binding) {
        activity = binding;
        files.attach(binding.getActivity());
        binding.addActivityResultListener(files);
    }

    @Override
    public void onReattachedToActivityForConfigChanges(ActivityPluginBinding binding) {
        onAttachedToActivity(binding);
    }

    @Override
    public void onDetachedFromActivityForConfigChanges() {
        activity.removeActivityResultListener(files);
        activity = null;
        files.detach();
    }

    @Override
    public void onDetachedFromActivity() {
        onDetachedFromActivityForConfigChanges();
        files.cancel();
    }

    @Override
    public void onMethodCall(MethodCall call, MethodChannel.Result result) {
        try {
            switch (call.method) {
                case "setWallpaper":
                    setWallpaper(
                            context,
                            call.argument("png"),
                            Boolean.TRUE.equals(call.argument("lock")),
                            Boolean.TRUE.equals(call.argument("home")));
                    result.success(null);
                    break;
                case "updateWidget":
                    Page.save(context, (String) call.arguments);
                    DayWidget.updateAll(context);
                    result.success(null);
                    break;
                case "canPinWidget":
                    result.success(canPinWidget(context));
                    break;
                case "pinWidget":
                    result.success(canPinWidget(context) && pinWidget(context));
                    break;
                case "saveFile":
                    files.save(
                            call.argument("bytes"),
                            call.argument("name"),
                            call.argument("mimeType"),
                            result);
                    break;
                case "openFile":
                    files.open(result);
                    break;
                default:
                    result.notImplemented();
            }
        } catch (Exception e) {
            result.error("failed", e.getMessage(), null);
        }
    }

    static void setWallpaper(Context context, byte[] png, boolean lock, boolean home)
            throws IOException {
        WallpaperManager wallpaper = WallpaperManager.getInstance(context);
        if (!wallpaper.isWallpaperSupported() || !wallpaper.isSetWallpaperAllowed()) {
            throw new IOException("This phone does not allow changing the wallpaper.");
        }
        int which =
                (lock ? WallpaperManager.FLAG_LOCK : 0) | (home ? WallpaperManager.FLAG_SYSTEM : 0);
        // Not backed up: the app redraws it every day anyway.
        int id = wallpaper.setStream(new ByteArrayInputStream(png), null, false, which);
        if (id == 0) throw new IOException("The phone refused the wallpaper.");
    }

    private static boolean canPinWidget(Context context) {
        return Build.VERSION.SDK_INT >= Build.VERSION_CODES.O
                && AppWidgetManager.getInstance(context).isRequestPinAppWidgetSupported();
    }

    private static boolean pinWidget(Context context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false;
        return AppWidgetManager.getInstance(context)
                .requestPinAppWidget(new ComponentName(context, DayWidget.class), null, null);
    }
}
