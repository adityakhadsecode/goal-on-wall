package com.goalonwall.android;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.Typeface;
import android.os.Build;
import android.os.Bundle;
import android.util.DisplayMetrics;
import android.util.SizeF;
import android.widget.RemoteViews;
import java.util.ArrayList;
import java.util.Calendar;
import java.util.GregorianCalendar;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/** The home-screen widget: today's sheet of the calendar on the app's Today page. */
public class DayWidget extends AppWidgetProvider {
    static final String ACTION_NEW_DAY = "com.goalonwall.android.NEW_DAY";

    @Override
    public void onReceive(Context context, Intent intent) {
        String action = intent.getAction();
        if (ACTION_NEW_DAY.equals(action)
                || Intent.ACTION_TIME_CHANGED.equals(action)
                || Intent.ACTION_TIMEZONE_CHANGED.equals(action)) {
            updateAll(context);
        } else {
            super.onReceive(context, intent);
        }
    }

    // Also sent after a restart and after an app update, which both drop the alarm.
    @Override
    public void onUpdate(Context context, AppWidgetManager manager, int[] ids) {
        updateAll(context);
    }

    @Override
    public void onAppWidgetOptionsChanged(
            Context context, AppWidgetManager manager, int id, Bundle options) {
        manager.updateAppWidget(id, views(context, options, new GregorianCalendar()));
    }

    @Override
    public void onDisabled(Context context) {
        context.getSystemService(AlarmManager.class).cancel(newDay(context));
    }

    static void updateAll(Context context) {
        AppWidgetManager manager = AppWidgetManager.getInstance(context);
        if (manager == null) return; // a device without widgets
        int[] ids = manager.getAppWidgetIds(new ComponentName(context, DayWidget.class));
        if (ids == null || ids.length == 0) return;
        Calendar now = new GregorianCalendar();
        for (int id : ids) {
            manager.updateAppWidget(id, views(context, manager.getAppWidgetOptions(id), now));
        }
        scheduleNextDay(context, now);
    }

    /**
     * An inexact alarm that does not wake the phone: a page nobody is looking at can wait until the
     * screen comes on. It needs no permission.
     */
    private static void scheduleNextDay(Context context, Calendar now) {
        context.getSystemService(AlarmManager.class)
                .set(AlarmManager.RTC, nextDay(now).getTimeInMillis(), newDay(context));
    }

    static Calendar nextDay(Calendar now) {
        Calendar next = (Calendar) now.clone();
        next.add(Calendar.DAY_OF_MONTH, 1);
        next.set(Calendar.HOUR_OF_DAY, 0);
        next.set(Calendar.MINUTE, 0);
        next.set(Calendar.SECOND, 1);
        next.set(Calendar.MILLISECOND, 0);
        return next;
    }

    private static PendingIntent newDay(Context context) {
        return PendingIntent.getBroadcast(
                context,
                0,
                new Intent(context, DayWidget.class).setAction(ACTION_NEW_DAY),
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    /** One widget, drawn at every size its home screen may show it at. */
    static RemoteViews views(Context context, Bundle options, Calendar now) {
        Page page = Page.load(context, now);
        List<SizeF> sizes = sizes(options);
        // The system rejects widgets whose pictures together exceed 1.5 screens.
        DisplayMetrics screen = context.getResources().getDisplayMetrics();
        long pixels = (long) screen.widthPixels * screen.heightPixels * 4 / 3;
        long each = pixels / (sizes.size() * (page.looksTheSameInTheDark() ? 1 : 2));

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            Map<SizeF, RemoteViews> bySize = new LinkedHashMap<>();
            for (SizeF size : sizes) bySize.put(size, views(context, page, size, each));
            return new RemoteViews(bySize);
        }
        RemoteViews portrait = views(context, page, sizes.get(0), each);
        if (sizes.size() == 1) return portrait;
        return new RemoteViews(views(context, page, sizes.get(1), each), portrait);
    }

    /** In dp, portrait first. */
    static List<SizeF> sizes(Bundle options) {
        List<SizeF> out = new ArrayList<>();
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            List<SizeF> exact =
                    options.getParcelableArrayList(AppWidgetManager.OPTION_APPWIDGET_SIZES);
            if (exact != null) {
                for (SizeF size : exact) {
                    // RemoteViews takes at most 16.
                    if (out.size() < 16 && !out.contains(size) && usable(size)) out.add(size);
                }
            }
            if (!out.isEmpty()) return out;
        }
        SizeF portrait =
                new SizeF(
                        options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH),
                        options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT));
        SizeF landscape =
                new SizeF(
                        options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH),
                        options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT));
        // Some home screens report nothing until the widget is resized.
        out.add(usable(portrait) ? portrait : new SizeF(150, 160));
        if (usable(landscape) && !landscape.equals(portrait)) out.add(landscape);
        return out;
    }

    private static boolean usable(SizeF size) {
        return size.getWidth() >= 40 && size.getHeight() >= 40;
    }

    private static RemoteViews views(Context context, Page page, SizeF size, long maxPixels) {
        RemoteViews views =
                new RemoteViews(context.getPackageName(), R.layout.goal_on_wall_widget);
        Bitmap light = draw(context, page, Page.LIGHT, size, maxPixels);
        Bitmap dark =
                page.looksTheSameInTheDark()
                        ? light
                        : draw(context, page, Page.DARK, size, maxPixels);
        views.setImageViewBitmap(R.id.goal_on_wall_light, light);
        views.setImageViewBitmap(R.id.goal_on_wall_dark, dark);
        views.setContentDescription(android.R.id.background, page.spoken());

        Intent open = context.getPackageManager().getLaunchIntentForPackage(context.getPackageName());
        if (open != null) {
            views.setOnClickPendingIntent(
                    android.R.id.background,
                    PendingIntent.getActivity(
                            context,
                            0,
                            open,
                            PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE));
        }
        return views;
    }

    static Bitmap draw(Context context, Page page, int mode, SizeF size, long maxPixels) {
        float w = size.getWidth();
        float h = size.getHeight();
        DisplayMetrics screen = context.getResources().getDisplayMetrics();
        float scale = Math.min(screen.density, (float) Math.sqrt(maxPixels / (w * h)));
        Bitmap bitmap =
                Bitmap.createBitmap(
                        Math.max(1, (int) (w * scale)),
                        Math.max(1, (int) (h * scale)),
                        Bitmap.Config.ARGB_8888);
        Canvas canvas = new Canvas(bitmap);
        canvas.scale(scale, scale);
        // The system rounds widgets off from Android 12 on; matching it keeps the corners whole.
        float radius =
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.S
                        ? context.getResources()
                                        .getDimension(
                                                android.R.dimen.system_app_widget_background_radius)
                                / screen.density
                        : 12;
        // The sheet has a fixed size, so large text can only grow so far.
        float text = Math.min(1.3f, context.getResources().getConfiguration().fontScale);
        new PagePainter(fonts(context)).paint(canvas, page, page.shades(mode), w, h, radius, text);
        return bitmap;
    }

    private static final Map<Integer, Typeface> loaded = new LinkedHashMap<>();

    private static PagePainter.Fonts fonts(Context context) {
        return (weight, width) -> {
            synchronized (loaded) {
                Typeface face = loaded.get(weight * 1000 + width);
                if (face == null) {
                    face = font(context, weight, width);
                    loaded.put(weight * 1000 + width, face);
                }
                return face;
            }
        };
    }

    private static Typeface font(Context context, int weight, int width) {
        Typeface face = null;
        // Before Android 8 a variable font cannot be told which weight to take.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            face =
                    new Typeface.Builder(
                                    context.getAssets(), "flutter_assets/assets/fonts/Archivo.ttf")
                            .setFontVariationSettings("'wght' " + weight + ", 'wdth' " + width)
                            .build();
        }
        if (face != null) return face;
        return Typeface.create(
                width < 100 ? "sans-serif-condensed" : "sans-serif",
                weight >= 600 ? Typeface.BOLD : Typeface.NORMAL);
    }
}
