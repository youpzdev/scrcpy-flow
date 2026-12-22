import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.PixelFormat;
import android.view.Surface;
import android.view.SurfaceControl;

import java.util.Random;

// scrcpy шлет кадры, только когда картинка меняется, вот и меняем ее как ебанутые
public final class Motion {
    private static final int TILE = 64;

    private Motion() {
    }

    public static void main(String[] args) throws Exception {
        int width = Integer.parseInt(args[0]);
        int height = Integer.parseInt(args[1]);
        float rate = Float.parseFloat(args[2]);
        long durationNs = Long.parseLong(args[3]) * 1_000_000_000L;

        SurfaceControl control = new SurfaceControl.Builder()
                .setName("motion-bench")
                .setBufferSize(width, height)
                .setFormat(PixelFormat.RGBX_8888)
                .setOpaque(true)
                .build();
        SurfaceControl.Transaction transaction = new SurfaceControl.Transaction();
        SurfaceControl.Transaction.class.getMethod("setLayerStack", SurfaceControl.class, int.class).invoke(transaction, control, 0);
        transaction.setLayer(control, Integer.MAX_VALUE - 1)
                .setFrameRate(control, rate, Surface.FRAME_RATE_COMPATIBILITY_FIXED_SOURCE, Surface.CHANGE_FRAME_RATE_ALWAYS)
                .setVisibility(control, true)
                .apply();

        Surface surface = new Surface(control);
        try {
            draw(surface, width, height, durationNs);
        } finally {
            surface.release();
            new SurfaceControl.Transaction().reparent(control, null).apply();
            control.release();
        }
    }

    private static void draw(Surface surface, int width, int height, long durationNs) {
        Random random = new Random(7);
        int[] colors = new int[256];
        for (int i = 0; i < colors.length; i++) {
            colors[i] = Color.HSVToColor(new float[] {90 + random.nextFloat() * 80, 0.3f + random.nextFloat() * 0.4f, 0.2f + random.nextFloat() * 0.5f});
        }
        Paint paint = new Paint();
        long start = System.nanoTime();
        long since = start;
        int frames = 0;
        for (long now = start; now - start < durationNs; now = System.nanoTime()) {
            float t = (now - start) / 1e9f;
            int ox = (int) (t * 420);
            int oy = (int) (t * 260);
            Canvas canvas = surface.lockHardwareCanvas();
            for (int y = -(oy % TILE); y < height; y += TILE) {
                for (int x = -(ox % TILE); x < width; x += TILE) {
                    int cell = ((x + ox) / TILE) * 31 + ((y + oy) / TILE) * 17;
                    paint.setColor(colors[cell & 255]);
                    canvas.drawRect(x, y, x + TILE, y + TILE, paint);
                }
            }
            for (int i = 0; i < 40; i++) {
                paint.setColor(0xff000000 | colors[i * 5] * 3);
                float speed = 0.6f + i * 0.05f;
                canvas.drawCircle(width / 2f + (float) Math.cos(t * speed + i) * width * 0.45f,
                        height / 2f + (float) Math.sin(t * speed * 1.3f + i) * height * 0.45f, 24 + i, paint);
            }
            surface.unlockCanvasAndPost(canvas);
            frames++;
            if (now - since >= 1_000_000_000L) {
                System.out.printf("fps %.1f%n", frames * 1e9 / (now - since));
                frames = 0;
                since = now;
            }
        }
    }
}
