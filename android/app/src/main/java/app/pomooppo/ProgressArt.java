package app.pomooppo;

import android.content.Context;
import android.graphics.Bitmap;

/**
 * The pixel-art progress bar in the countdown notification: Oppo's silhouette (the app's logo) walks along a
 * bar that fills up as the session goes on. Drawn pixel by pixel so it stays crisp.
 */
final class ProgressArt {
    /** The app's logo: the opossum silhouette (snout to the right, tail curling down on the left). */
    private static final String[] OPPO = {
        "................###........",
        "...............#####.......",
        ".......######..#####.......",
        ".....##########.####.......",
        "....##################.....",
        "...##################.##...",
        "...########################",
        "...######################..",
        "...###################.....",
        "..##################.......",
        ".#..##...##...##..##.......",
        "#...##...##...##..##.......",
        "#..........................",
        "#...#......................",
        ".###.......................",
    };
    static final int W = 150, H = 15, OW = 27, BAR = 12, SCALE = 6;

    private ProgressArt() {}

    /** @param progress how much of the session is done, 0 to 1 */
    static Bitmap draw(Context c, double progress) {
        int ink = c.getColor(R.color.widget_ink), mid = c.getColor(R.color.widget_mid);
        int[] px = new int[W * H];  // transparent: the notification's own background shows through
        int fill = (int) Math.round(Math.max(0, Math.min(1, progress)) * W);
        for (int x = 0; x < W; x++) px[(BAR + 1) * W + x] = mid;  // the track
        for (int y = BAR; y <= BAR + 1; y++) for (int x = 0; x < fill; x++) px[y * W + x] = ink;  // the done part
        int ox = Math.max(0, Math.min(W - OW, fill - OW));  // Oppo's snout at the end of the done part
        // A one-pixel gap where Oppo meets the bar, so the tail stays readable over it.
        for (int y = 0; y < H; y++)
            for (int x = 0; x < OW; x++) {
                if (OPPO[y].charAt(x) != '#') continue;
                for (int dy = -1; dy <= 1; dy++)
                    for (int dx = -1; dx <= 1; dx++) {
                        int X = ox + x + dx, Y = y + dy;
                        if (X >= 0 && X < W && (Y == BAR || Y == BAR + 1)) px[Y * W + X] = 0;
                    }
            }
        for (int y = 0; y < H; y++)
            for (int x = 0; x < OW; x++) if (OPPO[y].charAt(x) == '#') px[y * W + ox + x] = ink;
        Bitmap small = Bitmap.createBitmap(px, W, H, Bitmap.Config.ARGB_8888);
        return Bitmap.createScaledBitmap(small, W * SCALE, H * SCALE, false);  // no smoothing: crisp pixels
    }
}
