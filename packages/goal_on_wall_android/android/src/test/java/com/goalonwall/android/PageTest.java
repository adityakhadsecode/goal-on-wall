package com.goalonwall.android;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertTrue;

import java.nio.file.Files;
import java.nio.file.Paths;
import java.util.GregorianCalendar;
import org.json.JSONArray;
import org.json.JSONObject;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.RobolectricTestRunner;

@RunWith(RobolectricTestRunner.class)
public class PageTest {
    /** The same file is checked against the app's own arithmetic by home_widget_test.dart. */
    @Test
    public void saysWhatTheAppSays() throws Exception {
        String raw = new String(Files.readAllBytes(Paths.get("../test_cases/counts.json")), "UTF-8");
        JSONArray cases = new JSONArray(raw);
        assertTrue(cases.length() > 20);
        for (int i = 0; i < cases.length(); i++) {
            JSONObject c = cases.getJSONObject(i);
            Page page = new Page(snapshot(c.getString("type"), "", c.getString("start"), c.getString("end")), on(c.getString("today")));
            String about = c.toString();
            assertEquals(about, c.getString("figure"), page.figure);
            assertEquals(about, c.getString("unit"), page.unit);
            assertEquals(about, c.getInt("percent"), (int) Math.floor(page.fraction * 100));
        }
    }

    @Test
    public void aYearIsNamedAfterItself() throws Exception {
        JSONObject year = snapshot("year", "", "2020-1-1", "2020-1-1");
        assertEquals("2027", new Page(year, on("2027-01-01")).title);
    }

    @Test
    public void appearanceCanOverrideThePhone() throws Exception {
        JSONObject s = snapshot("year", "", "2020-1-1", "2020-1-1");
        Page page = new Page(s, on("2026-08-19"));
        assertEquals(0xFFFFFFFF, page.shades(Page.LIGHT).sheet);
        assertEquals(0xFF000000, page.shades(Page.DARK).sheet);
        page = new Page(s.put("appearance", "dark"), on("2026-08-19"));
        assertEquals(0xFF000000, page.shades(Page.LIGHT).sheet);
        assertTrue(page.looksTheSameInTheDark());
    }

    static JSONObject snapshot(String type, String name, String start, String end) throws Exception {
        return new JSONObject()
                .put("type", type)
                .put("name", name)
                .put("start", start)
                .put("end", end)
                .put("appearance", "system")
                .put("light", new JSONArray("[4294967295,4278190080,4278190080,4291611852,4294901760,4278190080]"))
                .put("dark", new JSONArray("[4278190080,4294967295,4294967295,4282664004,4294901760,4282664004]"));
    }

    static GregorianCalendar on(String iso) {
        String[] p = iso.split("-");
        return new GregorianCalendar(Integer.parseInt(p[0]), Integer.parseInt(p[1]) - 1, Integer.parseInt(p[2]), 23, 59);
    }
}
