package com.crownfall.app;
import com.badlogic.gdx.ApplicationAdapter;
import com.badlogic.gdx.Gdx;
import com.badlogic.gdx.graphics.Color;
import com.badlogic.gdx.graphics.GL20;
import com.badlogic.gdx.graphics.g2d.BitmapFont;
import com.badlogic.gdx.graphics.g2d.SpriteBatch;
import com.badlogic.gdx.graphics.glutils.ShapeRenderer;
import com.badlogic.gdx.utils.viewport.FitViewport;
import com.badlogic.gdx.utils.viewport.Viewport;

/** First rendering smoke test. Greybox only; no battle logic is implemented yet. */
public final class CrownfallGame extends ApplicationAdapter {
    private static final float WORLD_WIDTH = 480f;
    private static final float WORLD_HEIGHT = 800f;
    private final Color grass = new Color(0.20f, 0.48f, 0.27f, 1f);
    private final Color arena = new Color(0.35f, 0.62f, 0.34f, 1f);
    private final Color river = new Color(0.18f, 0.48f, 0.72f, 1f);
    private final Color bridge = new Color(0.58f, 0.39f, 0.22f, 1f);
    private final Color blue = new Color(0.20f, 0.48f, 0.92f, 1f);
    private final Color red = new Color(0.84f, 0.22f, 0.20f, 1f);
    private final Color gold = new Color(0.96f, 0.72f, 0.20f, 1f);
    private ShapeRenderer shapes;
    private SpriteBatch batch;
    private BitmapFont font;
    private Viewport viewport;

    @Override public void create() {
        shapes = new ShapeRenderer();
        batch = new SpriteBatch();
        font = new BitmapFont();
        viewport = new FitViewport(WORLD_WIDTH, WORLD_HEIGHT);
    }
    @Override public void resize(int width, int height) { viewport.update(width, height, true); }

    @Override public void render() {
        Gdx.gl.glClearColor(grass.r, grass.g, grass.b, 1f);
        Gdx.gl.glClear(GL20.GL_COLOR_BUFFER_BIT);
        viewport.apply();
        shapes.setProjectionMatrix(viewport.getCamera().combined);
        shapes.begin(ShapeRenderer.ShapeType.Filled);
        shapes.setColor(arena); shapes.rect(42f, 104f, 396f, 592f);
        shapes.setColor(river); shapes.rect(42f, 385f, 396f, 30f);
        shapes.setColor(bridge);
        shapes.rect(128f, 376f, 58f, 48f); shapes.rect(294f, 376f, 58f, 48f);
        drawTower(86f, 620f, red, 1f); drawTower(214f, 650f, red, 1.15f);
        drawTower(342f, 620f, red, 1f); drawTower(86f, 154f, blue, 1f);
        drawTower(214f, 124f, blue, 1.15f); drawTower(342f, 154f, blue, 1f);
        shapes.setColor(new Color(0.12f, 0.12f, 0.16f, 1f)); shapes.rect(0f, 0f, 480f, 96f);
        shapes.setColor(gold); shapes.rect(28f, 78f, 424f, 8f);
        shapes.setColor(new Color(0.55f, 0.28f, 0.78f, 1f)); shapes.rect(28f, 78f, 212f, 8f);
        for (int i = 0; i < 4; i++) {
            shapes.setColor(new Color(0.16f, 0.18f, 0.24f, 1f));
            shapes.rect(28f + i * 108f, 12f, 96f, 54f);
            shapes.setColor(gold); shapes.rect(28f + i * 108f, 12f, 96f, 3f);
        }
        shapes.end();
        batch.setProjectionMatrix(viewport.getCamera().combined);
        batch.begin();
        font.setColor(Color.WHITE); font.getData().setScale(1.7f);
        font.draw(batch, "CROWNFALL", 24f, 770f);
        font.getData().setScale(1f);
        font.draw(batch, "JAVA / LIBGDX ARENA TEST", 24f, 742f);
        font.draw(batch, "3:00", 220f, 710f);
        font.draw(batch, "5 ELIXIR", 28f, 96f);
        font.draw(batch, "KNIGHT", 42f, 42f);
        font.draw(batch, "ARCHER", 150f, 42f);
        font.draw(batch, "SPELL", 258f, 42f);
        font.draw(batch, "BUILDING", 366f, 42f);
        batch.end();
    }
    private void drawTower(float x, float y, Color color, float scale) {
        shapes.setColor(color);
        shapes.rect(x - 25f * scale, y - 25f * scale, 50f * scale, 50f * scale);
        shapes.setColor(new Color(0.88f, 0.84f, 0.70f, 1f));
        shapes.rect(x - 17f * scale, y - 17f * scale, 34f * scale, 34f * scale);
        shapes.setColor(color);
        shapes.rect(x - 8f * scale, y - 8f * scale, 16f * scale, 16f * scale);
    }
    @Override public void dispose() { shapes.dispose(); batch.dispose(); font.dispose(); }
}
