package com.goalonwall.android;

import android.graphics.Canvas;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.Rect;
import android.graphics.RectF;
import android.graphics.Typeface;
import android.text.TextPaint;
import android.text.TextUtils;

/**
 * Draws a {@link Page} as a sheet off the app's tear-off calendar.
 *
 * <p>Drawn as a picture because home-screen widgets cannot use an app's own fonts. All measures are
 * in dp.
 */
final class PagePainter {
    /** The app's typeface in the weights and widths the sheet needs. */
    interface Fonts {
        Typeface get(int weight, int width);
    }

    // Height of Archivo's figures and capitals as a share of the font size.
    private static final float CAPS = 0.686f;
    private static final int TICKS = 52;
    // Sizes are in dp and the canvas scales them up, so letter widths must not be rounded first.
    private static final int TEXT =
            Paint.ANTI_ALIAS_FLAG | Paint.SUBPIXEL_TEXT_FLAG | Paint.LINEAR_TEXT_FLAG;

    private final Fonts fonts;
    private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);

    PagePainter(Fonts fonts) {
        this.fonts = fonts;
    }

    void paint(Canvas canvas, Page page, Page.Shades s, float w, float h, float radius, float text) {
        float binding = clamp(h * 0.11f, 13, 20);
        paintSheet(canvas, s, w, h, radius, binding);

        float pad = clamp(Math.min(w, h) * 0.1f, 12, 18);
        float left = pad;
        float right = w - pad;
        float top = binding + pad;
        float bottom = h - pad;

        // What there is no room for goes, least important first.
        boolean wide = w >= h * 1.6f;
        if (h >= 130 || wide) {
            paintRule(canvas, page, s, left, right, bottom);
            bottom -= 11 + 10;
        }

        TextPaint date = type(s.today, 13 * text, 650);
        TextPaint unit = type(s.ink, 15 * text, 650);
        TextPaint title = type(s.inkSoft, 13 * text, 500);

        if (wide) {
            float room = (right - left) * 0.55f;
            float figureWidth = paintFigure(canvas, page.figure, s.ink, left, top, room, bottom);
            float x = left + figureWidth + 14;
            line(canvas, page.date, date, x, top + caps(date), right);
            line(canvas, page.title, title, x, bottom, right);
            line(canvas, page.unit, unit, x, bottom - caps(title) - 9, right);
        } else {
            line(canvas, page.date, date, left, top + caps(date), right);
            top += caps(date) + 11;
            if (h >= 150) {
                line(canvas, page.title, title, left, bottom, right);
                bottom -= caps(title) + 9;
            }
            line(canvas, page.unit, unit, left, bottom, right);
            bottom -= caps(unit) + 9;
            paintFigure(canvas, page.figure, s.ink, left, top, right - left, bottom);
        }
    }

    private void paintSheet(
            Canvas canvas, Page.Shades s, float w, float h, float radius, float binding) {
        Path sheet = new Path();
        sheet.addRoundRect(new RectF(0, 0, w, h), radius, radius, Path.Direction.CW);
        Path strip = new Path();
        strip.addRect(0, 0, w, binding, Path.Direction.CW);
        // Two punched holes with the wallpaper showing through.
        Path holes = new Path();
        float hole = Math.min(binding * 0.24f, 5);
        holes.addCircle(w * 0.25f, binding / 2, hole, Path.Direction.CW);
        holes.addCircle(w * 0.75f, binding / 2, hole, Path.Direction.CW);

        Path top = new Path(sheet);
        top.op(strip, Path.Op.INTERSECT);
        top.op(holes, Path.Op.DIFFERENCE);
        Path rest = new Path(sheet);
        rest.op(strip, Path.Op.DIFFERENCE);

        paint.setStyle(Paint.Style.FILL);
        paint.setColor(s.sheet);
        canvas.drawPath(rest, paint);
        paint.setColor(s.binding);
        canvas.drawPath(top, paint);
    }

    /** The passing time as a ruler, as on the app's own page. */
    private void paintRule(
            Canvas canvas, Page page, Page.Shades s, float left, float right, float bottom) {
        float width = right - left;
        // Half the marks when they would run together.
        int ticks = width >= 180 ? TICKS : TICKS / 2;
        paint.setStrokeWidth(1.5f);
        for (int i = 0; i < ticks; i++) {
            float x = left + clamp(i * width / (ticks - 1), 0.75f, width - 0.75f);
            paint.setColor(i < page.fraction * ticks ? s.ink : s.rule);
            canvas.drawLine(x, bottom, x, bottom - 6, paint);
        }
        if (page.running) {
            float x = left + clamp((float) page.fraction * width, 1.5f, width - 1.5f);
            paint.setStrokeWidth(3);
            paint.setColor(s.today);
            canvas.drawLine(x, bottom, x, bottom - 11, paint);
        }
    }

    /** As large as the box allows, standing on its bottom edge. Returns the width it took. */
    private float paintFigure(
            Canvas canvas, String figure, int color, float left, float top, float room, float bottom) {
        TextPaint p = new TextPaint(TEXT);
        p.setTypeface(fonts.get(850, 62));
        p.setLetterSpacing(-0.012f);
        p.setColor(color);
        // A thousands comma and the y of "Today" hang below the line.
        boolean hangs = figure.indexOf(',') >= 0 || figure.endsWith("y");
        float drop = hangs ? 0.16f : 0;
        float size = (bottom - top) / (CAPS + drop);
        p.setTextSize(size);
        float width = p.measureText(figure);
        if (width > room) {
            size *= room / width;
            width = room;
            p.setTextSize(size);
        }
        // Line up what the eye sees, not the space a figure carries on its left.
        Rect seen = new Rect();
        p.getTextBounds(figure, 0, 1, seen);
        canvas.drawText(figure, left - seen.left, bottom - size * drop, p);
        return width;
    }

    /** Shrinks a line a little before cutting it short. */
    private void line(Canvas canvas, String text, TextPaint p, float x, float y, float right) {
        float needed = p.measureText(text);
        if (needed > right - x) {
            p.setTextSize(p.getTextSize() * Math.max(0.8f, (right - x) / needed * 0.99f));
        }
        CharSequence fitted = TextUtils.ellipsize(text, p, right - x, TextUtils.TruncateAt.END);
        canvas.drawText(fitted, 0, fitted.length(), x, y, p);
    }

    private TextPaint type(int color, float size, int weight) {
        TextPaint p = new TextPaint(TEXT);
        p.setTypeface(fonts.get(weight, 100));
        p.setTextSize(size);
        p.setColor(color);
        return p;
    }

    private static float caps(TextPaint p) {
        return p.getTextSize() * CAPS;
    }

    private static float clamp(float v, float min, float max) {
        return Math.max(min, Math.min(max, v));
    }
}
