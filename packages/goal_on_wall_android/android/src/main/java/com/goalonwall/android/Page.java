package com.goalonwall.android;

import android.content.Context;
import android.content.SharedPreferences;
import java.text.NumberFormat;
import java.text.SimpleDateFormat;
import java.util.Calendar;
import java.util.Date;
import java.util.GregorianCalendar;
import java.util.Locale;
import java.util.TimeZone;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

/**
 * What one day's widget says.
 *
 * <p>The app supplies the calendar and the colours; the counting is done here, so the page can turn
 * at midnight without starting Flutter. It repeats WallCalendar.headlineOn and Progress from the
 * Dart code. test_cases/counts.json holds both to the same answers.
 */
final class Page {
    static final int LIGHT = 0;
    static final int DARK = 1;

    final String date;
    final String title;
    final String figure;
    final String unit;

    /** Share of the time that has passed, 0 to 1. */
    final double fraction;

    /** False before the first day and after the last. */
    final boolean running;

    private final int[][] colors = new int[2][];

    // Until the app has run once, count the current year on a Forest wall, which is also what the
    // app itself opens with.
    private static final String FIRST_RUN =
            "{\"type\":\"year\",\"name\":\"\",\"appearance\":\"system\",\"light\":["
                    + (0xFFF4F6F0L + "," + 0xFF13211AL + "," + 0xFF52625AL + ",")
                    + (0xFFD3DACFL + "," + 0xFFCF3219L + "," + 0xFF13211AL + "],\"dark\":[")
                    + (0xFF1A3D2DL + "," + 0xFFEAF2ECL + "," + 0xFFA9C4B5L + ",")
                    + (0xFF2F5743L + "," + 0xFFFF7F61L + "," + 0xFF2F5743L + "]}");

    static void save(Context context, String snapshot) throws JSONException {
        new Page(new JSONObject(snapshot), new GregorianCalendar()); // reject what cannot be shown
        prefs(context).edit().putString("page", snapshot).commit();
    }

    static Page load(Context context, Calendar now) {
        try {
            return new Page(new JSONObject(prefs(context).getString("page", FIRST_RUN)), now);
        } catch (JSONException e) {
            try {
                return new Page(new JSONObject(FIRST_RUN), now);
            } catch (JSONException impossible) {
                throw new IllegalStateException(impossible);
            }
        }
    }

    private static SharedPreferences prefs(Context context) {
        return context.getSharedPreferences("goal_on_wall_widget", Context.MODE_PRIVATE);
    }

    Page(JSONObject json, Calendar now) throws JSONException {
        int year = now.get(Calendar.YEAR);
        long today = day(year, now.get(Calendar.MONTH) + 1, now.get(Calendar.DAY_OF_MONTH));
        String type = json.getString("type");
        String name = json.getString("name").trim();

        long start;
        long end;
        String figure;
        String unit;
        if (type.equals("life")) {
            int[] born = date(json.getString("start"));
            int age = year - born[0];
            if (today < day(born[0] + age, born[1], born[2])) age--;
            age = clamp(age, 0, 150);
            int years = age < 80 ? 80 : (age / 10 + 1) * 10;
            start = day(born[0], born[1], born[2]);
            end = day(born[0] + years, born[1], born[2]) - 1;
            long sinceBirthday = today - day(born[0] + age, born[1], born[2]);
            int weeks = age * 52 + clamp((int) (sinceBirthday / 7), 0, 51);
            figure = count(weeks);
            unit = weeks == 1 ? "week lived" : "weeks lived";
        } else {
            if (type.equals("year")) {
                start = day(year, 1, 1);
                end = day(year, 12, 31);
                if (name.isEmpty()) name = String.valueOf(year);
            } else {
                int[] from = date(json.getString("start"));
                int[] to = date(json.getString("end"));
                start = day(from[0], from[1], from[2]);
                end = day(to[0], to[1], to[2]);
            }
            if (today < start) {
                figure = count(start - today);
                unit = start - today == 1 ? "day to the start" : "days to the start";
            } else if (today > end) {
                figure = count(today - end);
                unit = today - end == 1 ? "day since" : "days since";
            } else if (today == end) {
                figure = "Today";
                unit = "is the day";
            } else {
                figure = count(end - today);
                unit = end - today == 1 ? "day left" : "days left";
            }
        }

        SimpleDateFormat format = new SimpleDateFormat("EEE d MMM", Locale.ENGLISH);
        format.setTimeZone(now.getTimeZone());
        this.date = format.format(new Date(now.getTimeInMillis()));
        this.title = name;
        this.figure = figure;
        this.unit = unit;
        this.running = today >= start && today <= end;
        long total = Math.max(1, end - start + 1);
        this.fraction = Math.min(total, Math.max(0, today - start)) / (double) total;

        String appearance = json.getString("appearance");
        int[] light = ints(json.getJSONArray("light"));
        int[] dark = ints(json.getJSONArray("dark"));
        colors[LIGHT] = appearance.equals("dark") ? dark : light;
        colors[DARK] = appearance.equals("light") ? light : dark;
    }

    /** For a dark or a light home screen, unless the app is set to always look one way. */
    Shades shades(int mode) {
        return new Shades(colors[mode]);
    }

    boolean looksTheSameInTheDark() {
        return colors[LIGHT] == colors[DARK];
    }

    String spoken() {
        return title + ": " + figure + " " + unit;
    }

    static final class Shades {
        final int sheet;
        final int ink;
        final int inkSoft;
        final int rule;
        final int today;
        final int binding;

        private Shades(int[] c) {
            sheet = c[0];
            ink = c[1];
            inkSoft = c[2];
            rule = c[3];
            today = c[4];
            binding = c[5];
        }
    }

    /** Days since 1970. A 29 February outside a leap year becomes 1 March, as in Dart. */
    private static long day(int year, int month, int day) {
        GregorianCalendar c = new GregorianCalendar(TimeZone.getTimeZone("UTC"), Locale.ROOT);
        c.clear();
        c.set(year, month - 1, day);
        return Math.floorDiv(c.getTimeInMillis(), 86_400_000L);
    }

    private static int[] date(String iso) throws JSONException {
        try {
            String[] parts = iso.split("-");
            return new int[] {
                Integer.parseInt(parts[0]), Integer.parseInt(parts[1]), Integer.parseInt(parts[2])
            };
        } catch (RuntimeException e) {
            throw new JSONException("Not a date: " + iso);
        }
    }

    private static int[] ints(JSONArray a) throws JSONException {
        int[] out = new int[6];
        for (int i = 0; i < out.length; i++) out[i] = (int) a.getLong(i);
        return out;
    }

    private static int clamp(int v, int min, int max) {
        return Math.max(min, Math.min(max, v));
    }

    private static String count(long n) {
        return NumberFormat.getIntegerInstance(Locale.ENGLISH).format(n);
    }
}
