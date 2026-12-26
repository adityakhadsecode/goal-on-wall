package com.goalonwall.android;

import static org.junit.Assert.assertNull;
import static org.junit.Assert.assertThrows;
import static org.junit.Assert.assertTrue;
import static org.robolectric.Shadows.shadowOf;

import android.app.Application;
import android.app.WallpaperManager;
import android.graphics.BitmapFactory;
import android.os.ParcelFileDescriptor;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Paths;
import org.junit.Before;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.RuntimeEnvironment;

@RunWith(RobolectricTestRunner.class)
public class GoalOnWallPluginTest {
    private final Application app = RuntimeEnvironment.getApplication();
    private final WallpaperManager wallpaper = WallpaperManager.getInstance(app);
    private byte[] png;

    @Before
    public void image() throws IOException {
        png = Files.readAllBytes(Paths.get("src/main/res/drawable-nodpi/goal_on_wall_widget_preview.png"));
        shadowOf(app).grantPermissions("android.permission.READ_WALLPAPER_INTERNAL");
    }

    @Test
    public void setsOnlyTheScreenAskedFor() throws IOException {
        GoalOnWallPlugin.setWallpaper(app, png, true, false);
        assertTrue(sameImage(png, read(WallpaperManager.FLAG_LOCK)));
        assertNull(read(WallpaperManager.FLAG_SYSTEM));
    }

    @Test
    public void setsBoth() throws IOException {
        GoalOnWallPlugin.setWallpaper(app, png, true, true);
        assertTrue(sameImage(png, read(WallpaperManager.FLAG_LOCK)));
        assertTrue(sameImage(png, read(WallpaperManager.FLAG_SYSTEM)));
    }

    @Test
    public void saysSoWhenThePhoneForbidsIt() {
        shadowOf(wallpaper).setIsSetWallpaperAllowed(false);
        assertThrows(IOException.class, () -> GoalOnWallPlugin.setWallpaper(app, png, true, false));
    }

    /** The stand-in for WallpaperManager re-encodes what it is given. */
    private static boolean sameImage(byte[] a, byte[] b) {
        return b != null
                && BitmapFactory.decodeByteArray(a, 0, a.length)
                        .sameAs(BitmapFactory.decodeByteArray(b, 0, b.length));
    }

    private byte[] read(int which) throws IOException {
        ParcelFileDescriptor file = wallpaper.getWallpaperFile(which);
        if (file == null) return null;
        try (InputStream in = new ParcelFileDescriptor.AutoCloseInputStream(file)) {
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            in.transferTo(out);
            return out.toByteArray();
        }
    }
}
