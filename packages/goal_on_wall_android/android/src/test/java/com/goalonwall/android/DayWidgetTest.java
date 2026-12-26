package com.goalonwall.android;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertNotNull;
import static org.junit.Assert.assertTrue;
import static org.robolectric.Shadows.shadowOf;

import android.app.AlarmManager;
import android.app.Application;
import android.appwidget.AppWidgetManager;
import android.content.Intent;
import android.graphics.Bitmap;
import android.graphics.drawable.BitmapDrawable;
import android.os.Bundle;
import android.util.SizeF;
import android.view.View;
import android.widget.ImageView;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Calendar;
import java.util.GregorianCalendar;
import java.util.TimeZone;
import org.junit.After;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.RuntimeEnvironment;
import org.robolectric.annotation.Config;
import org.robolectric.shadows.ShadowAlarmManager;
import org.robolectric.shadows.ShadowAppWidgetManager;

/** On Android 9, which has one size per orientation, and 15, which has a list of them. */
@RunWith(RobolectricTestRunner.class)
@Config(sdk = {28, 35})
public class DayWidgetTest {
    private final Application app = RuntimeEnvironment.getApplication();
    private final AppWidgetManager manager = AppWidgetManager.getInstance(app);
    private final ShadowAppWidgetManager home = shadowOf(manager);
    private final TimeZone zone = TimeZone.getDefault();

    @After
    public void restoreZone() {
        TimeZone.setDefault(zone);
    }

    @Test
    public void countsTheYearUntilTheAppHasRun() {
        int id = home.createWidget(DayWidget.class, R.layout.goal_on_wall_widget);
        int year = new GregorianCalendar().get(Calendar.YEAR);
        assertTrue(spoken(id), spoken(id).startsWith(year + ": "));
    }

    @Test
    public void showsWhatTheAppHandsIt() throws Exception {
        int id = home.createWidget(DayWidget.class, R.layout.goal_on_wall_widget);
        Page.save(app, PageTest.snapshot("goal", "Marathon", "2000-1-1", "2000-1-2").toString());
        DayWidget.updateAll(app);
        assertTrue(spoken(id), spoken(id).matches("Marathon: [\\d,]+ days since"));

        View view = home.getViewFor(id);
        for (int image : new int[] {R.id.goal_on_wall_light, R.id.goal_on_wall_dark}) {
            Bitmap page = ((BitmapDrawable) ((ImageView) view.findViewById(image)).getDrawable()).getBitmap();
            assertTrue(page.getWidth() > 100);
        }
    }

    @Test
    public void aBrokenSnapshotIsRefused() throws Exception {
        Page.save(app, PageTest.snapshot("goal", "Marathon", "2026-1-1", "2026-1-2").toString());
        try {
            Page.save(app, "{\"type\":\"goal\"}");
            throw new AssertionError("accepted");
        } catch (org.json.JSONException expected) {
        }
        assertEquals("Marathon", Page.load(app, new GregorianCalendar()).title);
    }

    @Test
    public void turnsThePageAtMidnight() {
        home.createWidget(DayWidget.class, R.layout.goal_on_wall_widget);
        ShadowAlarmManager alarms = shadowOf(app.getSystemService(AlarmManager.class));
        ShadowAlarmManager.ScheduledAlarm alarm = alarms.peekNextScheduledAlarm();
        assertNotNull(alarm);
        assertEquals(AlarmManager.RTC, alarm.getType());
        assertEquals(1, alarms.getScheduledAlarms().size());

        // When it goes off, the next one is set.
        Intent newDay = shadowOf(alarm.operation).getSavedIntent();
        assertEquals(DayWidget.ACTION_NEW_DAY, newDay.getAction());
        shadowOf(app.getSystemService(AlarmManager.class)).getScheduledAlarms().clear();
        new DayWidget().onReceive(app, newDay);
        assertEquals(1, alarms.getScheduledAlarms().size());

        new DayWidget().onDisabled(app);
        assertEquals(0, alarms.getScheduledAlarms().size());
    }

    @Test
    public void midnightIsMidnightOnClockChangeDaysToo() {
        TimeZone.setDefault(TimeZone.getTimeZone("America/New_York"));
        for (int[] day : new int[][] {{2026, 2, 7}, {2026, 2, 8}, {2026, 10, 1}, {2026, 11, 31}}) {
            Calendar now = new GregorianCalendar(day[0], day[1], day[2], 23, 59, 59);
            Calendar next = DayWidget.nextDay(now);
            assertEquals(0, next.get(Calendar.HOUR_OF_DAY));
            assertEquals(2000, next.getTimeInMillis() - now.getTimeInMillis());
        }
    }

    @Test
    public void noWidgetNoAlarm() {
        DayWidget.updateAll(app);
        assertEquals(0, shadowOf(app.getSystemService(AlarmManager.class)).getScheduledAlarms().size());
    }

    @Test
    public void drawsEachSizeTheHomeScreenAsksFor() {
        Bundle options = new Bundle();
        options.putInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 160);
        options.putInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 200);
        options.putInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 300);
        options.putInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 110);
        assertEquals(Arrays.asList(new SizeF(160, 200), new SizeF(300, 110)), DayWidget.sizes(options));
        assertEquals(1, DayWidget.sizes(new Bundle()).size());
        DayWidget.views(app, options, new GregorianCalendar());
    }

    @Test
    @Config(sdk = 35)
    public void prefersTheExactSizes() {
        Bundle options = new Bundle();
        SizeF one = new SizeF(170, 190);
        options.putParcelableArrayList(
                AppWidgetManager.OPTION_APPWIDGET_SIZES, new ArrayList<>(Arrays.asList(one, one)));
        assertEquals(Arrays.asList(one), DayWidget.sizes(options));
    }

    @Test
    public void staysWithinTheSystemsPictureLimit() {
        long budget = 100_000;
        Page page = Page.load(app, new GregorianCalendar());
        Bitmap big = DayWidget.draw(app, page, Page.LIGHT, new SizeF(800, 600), budget);
        assertTrue((long) big.getWidth() * big.getHeight() <= budget);
    }

    private String spoken(int id) {
        return String.valueOf(home.getViewFor(id).findViewById(android.R.id.background).getContentDescription());
    }
}
