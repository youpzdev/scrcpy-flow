#include "common.h"

#include <stdio.h>
#include <stdlib.h>

#include "panel_icons.h"
#include "panel_model.h"

// Every failure is collected and printed, the program fails at the end
static int failures;

#define CHECK_EQ(NAME, GOT, WANT) \
    check_eq(__LINE__, NAME, (long long) (GOT), (long long) (WANT))

static void
check_eq(int line, const char *name, long long got, long long want) {
    if (got != want) {
        printf("FAIL test_panel.c:%d %s: got %lld, want %lld\n", line, name,
               got, want);
        ++failures;
    }
}

static const float SCALES[] = {1.f, 1.25f, 1.5f, 1.75f, 2.f, 3.f};

static const struct sc_panel_caps FULL = {.keys = true, .control = true};
static const struct sc_panel_caps NO_CONTROL = {.keys = false,
                                               .control = false};
static const struct sc_panel_caps KEYS_ONLY = {.keys = true,
                                              .control = false};

static unsigned
count_kind(const struct sc_panel_layout *layout,
           enum sc_panel_item_kind kind) {
    unsigned n = 0;
    for (unsigned i = 0; i < layout->count; ++i) {
        n += layout->items[i].kind == kind;
    }
    return n;
}

static void
test_layout_full(void) {
    struct sc_panel_layout l;
    sc_panel_layout_compute(&l, FULL, 1.f);

    CHECK_EQ("full buttons", count_kind(&l, SC_PANEL_ITEM_BUTTON), 9);
    CHECK_EQ("full separators", count_kind(&l, SC_PANEL_ITEM_SEPARATOR), 2);
    CHECK_EQ("full width at 100%", l.width, 56);
    CHECK_EQ("full height at 100%", l.height, 434);

    const struct sc_panel_rect *back =
        sc_panel_layout_button_rect(&l, SC_PANEL_BUTTON_BACK);
    CHECK_EQ("back present", back != NULL, 1);
    if (back) {
        CHECK_EQ("back x", back->x, 8);
        CHECK_EQ("back y", back->y, 8);
        CHECK_EQ("back w", back->w, 40);
        CHECK_EQ("back h", back->h, 40);
    }
    const struct sc_panel_rect *vol =
        sc_panel_layout_button_rect(&l, SC_PANEL_BUTTON_VOLUME_UP);
    CHECK_EQ("volume up present", vol != NULL, 1);
    if (vol) {
        // 3 buttons, 2 gaps, then gap + separator row + gap
        CHECK_EQ("volume up y", vol->y, 8 + 3 * 40 + 2 * 4 + 4 + 9 + 4);
    }

    sc_panel_layout_compute(&l, FULL, 1.5f);
    CHECK_EQ("full width at 150%", l.width, 84);
    CHECK_EQ("full height at 150%", l.height, 651);
    sc_panel_layout_compute(&l, FULL, 2.f);
    CHECK_EQ("full width at 200%", l.width, 112);
    CHECK_EQ("full height at 200%", l.height, 868);
}

static void
test_layout_caps(void) {
    struct sc_panel_layout l;

    sc_panel_layout_compute(&l, NO_CONTROL, 1.f);
    CHECK_EQ("no control: items", l.count, 1);
    CHECK_EQ("no control: fullscreen only",
             sc_panel_layout_button_rect(&l, SC_PANEL_BUTTON_FULLSCREEN)
                 != NULL, 1);
    for (int b = 0; b < SC_PANEL_BUTTON_COUNT; ++b) {
        if (b != SC_PANEL_BUTTON_FULLSCREEN) {
            CHECK_EQ("no control: device button hidden",
                     sc_panel_layout_button_rect(&l, b) != NULL, 0);
        }
    }

    sc_panel_layout_compute(&l, KEYS_ONLY, 1.f);
    CHECK_EQ("keys only: buttons", count_kind(&l, SC_PANEL_ITEM_BUTTON), 7);
    CHECK_EQ("keys only: separators",
             count_kind(&l, SC_PANEL_ITEM_SEPARATOR), 2);
    CHECK_EQ("keys only: screen hidden",
             sc_panel_layout_button_rect(&l, SC_PANEL_BUTTON_SCREEN) != NULL,
             0);
    CHECK_EQ("keys only: rotate hidden",
             sc_panel_layout_button_rect(&l, SC_PANEL_BUTTON_ROTATE) != NULL,
             0);

    for (int b = 0; b < SC_PANEL_BUTTON_COUNT; ++b) {
        CHECK_EQ("visible matches layout (full)",
                 sc_panel_button_visible(b, FULL), 1);
    }
}

static void
test_layout_geometry(void) {
    for (unsigned s = 0; s < ARRAY_LEN(SCALES); ++s) {
        struct sc_panel_layout l;
        sc_panel_layout_compute(&l, FULL, SCALES[s]);

        int32_t previous_bottom = 0;
        for (unsigned i = 0; i < l.count; ++i) {
            const struct sc_panel_rect *r = &l.items[i].rect;
            if (r->y < previous_bottom) {
                printf("FAIL test_panel.c:%d overlap at scale %.2f item %u: "
                       "y=%d, previous bottom=%d\n", __LINE__, SCALES[s], i,
                       (int) r->y, (int) previous_bottom);
                ++failures;
            }
            previous_bottom = r->y + r->h;
            if (r->x < 0 || r->x + r->w > l.width || r->h <= 0) {
                printf("FAIL test_panel.c:%d item %u outside the panel at "
                       "scale %.2f: rect=%d,%d %dx%d width=%d\n", __LINE__, i,
                       SCALES[s], (int) r->x, (int) r->y, (int) r->w,
                       (int) r->h, (int) l.width);
                ++failures;
            }
        }
        if (previous_bottom > l.height) {
            printf("FAIL test_panel.c:%d last bottom %d > height %d at scale "
                   "%.2f\n", __LINE__, (int) previous_bottom, (int) l.height,
                   SCALES[s]);
            ++failures;
        }
    }
}

static void
test_hit(void) {
    for (unsigned s = 0; s < ARRAY_LEN(SCALES); ++s) {
        struct sc_panel_layout l;
        sc_panel_layout_compute(&l, FULL, SCALES[s]);

        for (int b = 0; b < SC_PANEL_BUTTON_COUNT; ++b) {
            const struct sc_panel_rect *r = sc_panel_layout_button_rect(&l, b);
            if (!r) {
                CHECK_EQ("button missing from the layout", b, -2);
                continue;
            }
            CHECK_EQ("hit center", sc_panel_layout_hit(&l, r->x + r->w / 2,
                                                        r->y + r->h / 2), b);
            CHECK_EQ("hit left edge",
                     sc_panel_layout_hit(&l, r->x, r->y + r->h / 2), b);
            CHECK_EQ("miss left of left edge",
                     sc_panel_layout_hit(&l, r->x - 1, r->y + r->h / 2),
                     SC_PANEL_NO_BUTTON);
            CHECK_EQ("hit last column",
                     sc_panel_layout_hit(&l, r->x + r->w - 1, r->y + r->h / 2),
                     b);
            CHECK_EQ("miss right edge",
                     sc_panel_layout_hit(&l, r->x + r->w, r->y + r->h / 2),
                     SC_PANEL_NO_BUTTON);
            CHECK_EQ("hit top edge",
                     sc_panel_layout_hit(&l, r->x + r->w / 2, r->y), b);
            CHECK_EQ("hit last row",
                     sc_panel_layout_hit(&l, r->x + r->w / 2, r->y + r->h - 1),
                     b);
            // the row under a button is a gap or a separator, never a button
            CHECK_EQ("miss bottom edge",
                     sc_panel_layout_hit(&l, r->x + r->w / 2, r->y + r->h),
                     SC_PANEL_NO_BUTTON);
        }
    }
}

// Cursor positions, at the scale 1
static void
center_of(const struct sc_panel_model *m, enum sc_panel_button b, int32_t *x,
          int32_t *y) {
    const struct sc_panel_rect *r = sc_panel_layout_button_rect(&m->layout, b);
    *x = r->x + r->w / 2;
    *y = r->y + r->h / 2;
}

static void
test_press_key_button(void) {
    struct sc_panel_model m;
    sc_panel_model_init(&m, FULL, 1.f);
    struct sc_panel_action a;
    int32_t x, y;

    center_of(&m, SC_PANEL_BUTTON_VOLUME_DOWN, &x, &y);
    bool sent = sc_panel_model_mouse_down(&m, x, y, &a);
    CHECK_EQ("volume down: press sends", sent, 1);
    CHECK_EQ("volume down: press button", a.button,
             SC_PANEL_BUTTON_VOLUME_DOWN);
    CHECK_EQ("volume down: press type", a.type, SC_PANEL_ACTION_DOWN);

    // another press while one is held does nothing
    int32_t hx, hy;
    center_of(&m, SC_PANEL_BUTTON_HOME, &hx, &hy);
    CHECK_EQ("second press ignored",
             sc_panel_model_mouse_down(&m, hx, hy, &a), 0);

    // the cursor leaves the panel, the release still goes to the same button
    sent = sc_panel_model_mouse_up(&m, 500, 900, &a);
    CHECK_EQ("volume down: release sends", sent, 1);
    CHECK_EQ("volume down: release button", a.button,
             SC_PANEL_BUTTON_VOLUME_DOWN);
    CHECK_EQ("volume down: release type", a.type, SC_PANEL_ACTION_UP);

    CHECK_EQ("release without press", sc_panel_model_mouse_up(&m, x, y, &a),
             0);
}

static void
test_press_moves_to_other_button(void) {
    struct sc_panel_model m;
    sc_panel_model_init(&m, FULL, 1.f);
    struct sc_panel_action a;
    int32_t x, y, ox, oy;

    center_of(&m, SC_PANEL_BUTTON_BACK, &x, &y);
    center_of(&m, SC_PANEL_BUTTON_HOME, &ox, &oy);
    CHECK_EQ("back: press", sc_panel_model_mouse_down(&m, x, y, &a), 1);
    sc_panel_model_mouse_move(&m, ox, oy);
    CHECK_EQ("hover follows the cursor", m.hover, SC_PANEL_BUTTON_HOME);
    CHECK_EQ("pressed stays", m.pressed, SC_PANEL_BUTTON_BACK);

    bool sent = sc_panel_model_mouse_up(&m, ox, oy, &a);
    CHECK_EQ("release sends", sent, 1);
    CHECK_EQ("release goes to the pressed button", a.button,
             SC_PANEL_BUTTON_BACK);
    CHECK_EQ("release type", a.type, SC_PANEL_ACTION_UP);
}

static void
test_press_click_button(void) {
    struct sc_panel_model m;
    sc_panel_model_init(&m, FULL, 1.f);
    struct sc_panel_action a;
    int32_t x, y, ox, oy;

    center_of(&m, SC_PANEL_BUTTON_ROTATE, &x, &y);
    CHECK_EQ("rotate: press sends nothing",
             sc_panel_model_mouse_down(&m, x, y, &a), 0);
    CHECK_EQ("rotate: pressed", m.pressed, SC_PANEL_BUTTON_ROTATE);
    bool sent = sc_panel_model_mouse_up(&m, x, y, &a);
    CHECK_EQ("rotate: click sends", sent, 1);
    CHECK_EQ("rotate: click button", a.button, SC_PANEL_BUTTON_ROTATE);
    CHECK_EQ("rotate: click type", a.type, SC_PANEL_ACTION_CLICK);
    CHECK_EQ("rotate: released", m.pressed, SC_PANEL_NO_BUTTON);

    // released over another button: no click on either
    center_of(&m, SC_PANEL_BUTTON_FULLSCREEN, &ox, &oy);
    CHECK_EQ("fullscreen: press", sc_panel_model_mouse_down(&m, ox, oy, &a),
             0);
    sent = sc_panel_model_mouse_up(&m, x, y, &a);
    CHECK_EQ("click cancelled by moving away", sent, 0);
    CHECK_EQ("click cancelled: released", m.pressed, SC_PANEL_NO_BUTTON);
}

static void
test_cancel(void) {
    struct sc_panel_model m;
    sc_panel_model_init(&m, FULL, 1.f);
    struct sc_panel_action a;
    int32_t x, y;

    center_of(&m, SC_PANEL_BUTTON_POWER, &x, &y);
    CHECK_EQ("power: press", sc_panel_model_mouse_down(&m, x, y, &a), 1);
    bool sent = sc_panel_model_cancel(&m, &a);
    CHECK_EQ("cancel releases the key", sent, 1);
    CHECK_EQ("cancel button", a.button, SC_PANEL_BUTTON_POWER);
    CHECK_EQ("cancel type", a.type, SC_PANEL_ACTION_UP);
    CHECK_EQ("cancel clears pressed", m.pressed, SC_PANEL_NO_BUTTON);
    CHECK_EQ("cancel clears hover", m.hover, SC_PANEL_NO_BUTTON);
    // the later release of the mouse must not release a second time
    CHECK_EQ("no second release", sc_panel_model_mouse_up(&m, x, y, &a), 0);
    CHECK_EQ("cancel without press", sc_panel_model_cancel(&m, &a), 0);

    center_of(&m, SC_PANEL_BUTTON_ROTATE, &x, &y);
    CHECK_EQ("rotate: press", sc_panel_model_mouse_down(&m, x, y, &a), 0);
    CHECK_EQ("cancel of a click button sends nothing",
             sc_panel_model_cancel(&m, &a), 0);
    CHECK_EQ("cancel of a click button clears pressed", m.pressed,
             SC_PANEL_NO_BUTTON);
}

static void
press_center(struct sc_panel_model *m, enum sc_panel_button button,
             unsigned *downs, unsigned *ups, unsigned *clicks) {
    const struct sc_panel_rect *r =
        sc_panel_layout_button_rect(&m->layout, button);
    int32_t x = r->x + r->w / 2;
    int32_t y = r->y + r->h / 2;
    struct sc_panel_action action;
    *downs = 0;
    *ups = 0;
    *clicks = 0;
    if (sc_panel_model_mouse_down(m, x, y, &action)) {
        *downs += action.type == SC_PANEL_ACTION_DOWN;
    }
    if (sc_panel_model_mouse_up(m, x, y, &action)) {
        *ups += action.type == SC_PANEL_ACTION_UP;
        *clicks += action.type == SC_PANEL_ACTION_CLICK;
    }
}

static void
test_paused(void) {
    struct sc_panel_model m;
    unsigned downs, ups, clicks;
    sc_panel_model_init(&m, FULL, 1.f);

    sc_panel_model_set_paused(&m, true);
    press_center(&m, SC_PANEL_BUTTON_BACK, &downs, &ups, &clicks);
    CHECK_EQ("paused: downs", downs, 0);
    CHECK_EQ("paused: ups", ups, 0);
    press_center(&m, SC_PANEL_BUTTON_ROTATE, &downs, &ups, &clicks);
    CHECK_EQ("paused: rotate clicks", clicks, 0);
    press_center(&m, SC_PANEL_BUTTON_FULLSCREEN, &downs, &ups, &clicks);
    CHECK_EQ("paused: fullscreen clicks", clicks, 1);

    sc_panel_model_set_paused(&m, false);
    press_center(&m, SC_PANEL_BUTTON_BACK, &downs, &ups, &clicks);
    CHECK_EQ("resumed: downs", downs, 1);
    CHECK_EQ("resumed: ups", ups, 1);
}

static void
test_paused_while_pressed(void) {
    struct sc_panel_model m;
    struct sc_panel_action action;
    sc_panel_model_init(&m, FULL, 1.f);
    const struct sc_panel_rect *r =
        sc_panel_layout_button_rect(&m.layout, SC_PANEL_BUTTON_VOLUME_UP);

    bool down = sc_panel_model_mouse_down(&m, r->x, r->y, &action);
    sc_panel_model_set_paused(&m, true);
    bool up = sc_panel_model_mouse_up(&m, r->x, r->y, &action);
    CHECK_EQ("pressed before the pause", down, 1);
    CHECK_EQ("released during the pause", up, 1);
    CHECK_EQ("released type", action.type, SC_PANEL_ACTION_UP);
}

static void
test_hidden(void) {
    struct sc_panel_model m;
    unsigned downs, ups, clicks;
    sc_panel_model_init(&m, FULL, 1.f);

    sc_panel_model_set_visible(&m, false);
    press_center(&m, SC_PANEL_BUTTON_VOLUME_UP, &downs, &ups, &clicks);
    CHECK_EQ("hidden: downs", downs, 0);
    CHECK_EQ("hidden: ups", ups, 0);
    press_center(&m, SC_PANEL_BUTTON_FULLSCREEN, &downs, &ups, &clicks);
    CHECK_EQ("hidden: fullscreen clicks", clicks, 0);

    sc_panel_model_set_visible(&m, true);
    press_center(&m, SC_PANEL_BUTTON_VOLUME_UP, &downs, &ups, &clicks);
    CHECK_EQ("shown again: downs", downs, 1);
    CHECK_EQ("shown again: ups", ups, 1);
}

static void
test_random_sequences(void) {
    uint32_t seed = 12345;
    for (unsigned run = 0; run < 200; ++run) {
        struct sc_panel_model m;
        sc_panel_model_init(&m, FULL, 1.f);
        int downs[SC_PANEL_BUTTON_COUNT] = {0};
        int ups[SC_PANEL_BUTTON_COUNT] = {0};
        struct sc_panel_action a;

        for (unsigned step = 0; step < 100; ++step) {
            seed = seed * 1664525u + 1013904223u;
            unsigned op = (seed >> 24) % 6;
            seed = seed * 1664525u + 1013904223u;
            int32_t x = (int32_t) ((seed >> 16) % 80) - 10;
            seed = seed * 1664525u + 1013904223u;
            int32_t y = (int32_t) ((seed >> 16) % 460) - 10;

            bool sent = false;
            switch (op) {
                case 0:
                case 1:
                    sent = sc_panel_model_mouse_down(&m, x, y, &a);
                    break;
                case 2:
                case 3:
                    sent = sc_panel_model_mouse_up(&m, x, y, &a);
                    break;
                case 4:
                    sc_panel_model_mouse_move(&m, x, y);
                    break;
                default:
                    sent = sc_panel_model_cancel(&m, &a);
                    break;
            }
            if (sent && a.type == SC_PANEL_ACTION_DOWN) {
                ++downs[a.button];
            } else if (sent && a.type == SC_PANEL_ACTION_UP) {
                ++ups[a.button];
            }
            // a key is never released without being held, nor held twice
            for (int b = 0; b < SC_PANEL_BUTTON_COUNT; ++b) {
                int held = downs[b] - ups[b];
                int expected = m.pressed == b && sc_panel_button_is_key(b);
                if (held != expected) {
                    printf("FAIL test_panel.c:%d run %u step %u button %d: "
                           "held=%d, expected=%d (downs=%d, ups=%d)\n",
                           __LINE__, run, step, b, held, expected, downs[b],
                           ups[b]);
                    ++failures;
                }
            }
        }

        if (sc_panel_model_cancel(&m, &a) && a.type == SC_PANEL_ACTION_UP) {
            ++ups[a.button];
        }
        for (int b = 0; b < SC_PANEL_BUTTON_COUNT; ++b) {
            if (downs[b] != ups[b]) {
                printf("FAIL test_panel.c:%d run %u button %d: downs=%d, "
                       "ups=%d at the end\n", __LINE__, run, b, downs[b],
                       ups[b]);
                ++failures;
            }
        }
    }
}

static void
test_revision(void) {
    struct sc_panel_model m;
    sc_panel_model_init(&m, FULL, 1.f);
    int32_t x, y;
    center_of(&m, SC_PANEL_BUTTON_BACK, &x, &y);

    unsigned r0 = m.revision;
    sc_panel_model_mouse_move(&m, x, y);
    CHECK_EQ("hover enter changes the revision", m.revision, r0 + 1);
    sc_panel_model_mouse_move(&m, x + 1, y);
    CHECK_EQ("move inside a button keeps the revision", m.revision, r0 + 1);
    sc_panel_model_mouse_leave(&m);
    CHECK_EQ("leave changes the revision", m.revision, r0 + 2);
    sc_panel_model_mouse_leave(&m);
    CHECK_EQ("second leave keeps the revision", m.revision, r0 + 2);

    sc_panel_model_set_screen_off(&m, true);
    CHECK_EQ("screen off changes the revision", m.revision, r0 + 3);
    sc_panel_model_set_screen_off(&m, true);
    CHECK_EQ("same screen state keeps the revision", m.revision, r0 + 3);
}

static struct sc_panel_placement_params
placement(int32_t parent_x, int32_t parent_w) {
    struct sc_panel_placement_params p = {
        .parent_x = parent_x,
        .parent_y = 100,
        .parent_w = parent_w,
        .parent_h = 800,
        .panel_w = 56,
        .panel_h = 434,
        .gap = 8,
        .bounds_x = 0,
        .bounds_y = 0,
        .bounds_w = 1920,
        .bounds_h = 1040,
    };
    return p;
}

static void
test_placement(void) {
    struct sc_panel_placement_params p = placement(100, 500);
    struct sc_panel_placement r = sc_panel_place(&p);
    CHECK_EQ("room on the right: visible", r.visible, 1);
    CHECK_EQ("room on the right: side", r.right, 1);
    CHECK_EQ("room on the right: offset x", r.offset_x, 508);
    CHECK_EQ("room on the right: offset y", r.offset_y, 0);

    // right edge of the panel exactly on the right edge of the monitor
    p = placement(1920 - 56 - 8 - 500, 500);
    r = sc_panel_place(&p);
    CHECK_EQ("exact fit on the right: side", r.right, 1);
    CHECK_EQ("exact fit on the right: visible", r.visible, 1);

    // one pixel more: the panel goes to the left
    p = placement(1920 - 56 - 8 - 500 + 1, 500);
    r = sc_panel_place(&p);
    CHECK_EQ("one pixel short on the right: visible", r.visible, 1);
    CHECK_EQ("one pixel short on the right: side", r.right, 0);
    CHECK_EQ("one pixel short on the right: offset x", r.offset_x, -64);

    // left edge of the panel exactly on the left edge of the monitor
    p = placement(64, 1920 - 64);
    r = sc_panel_place(&p);
    CHECK_EQ("exact fit on the left: visible", r.visible, 1);
    CHECK_EQ("exact fit on the left: side", r.right, 0);

    p = placement(63, 1920 - 63);
    r = sc_panel_place(&p);
    CHECK_EQ("no room on both sides: visible", r.visible, 0);

    // second monitor on the left of the origin
    p = placement(-1500, 500);
    p.bounds_x = -1920;
    r = sc_panel_place(&p);
    CHECK_EQ("negative monitor: visible", r.visible, 1);
    CHECK_EQ("negative monitor: side", r.right, 1);

    // vertical position
    p = placement(100, 500);
    p.parent_y = 800;
    r = sc_panel_place(&p);
    CHECK_EQ("low window: visible", r.visible, 1);
    CHECK_EQ("low window: panel pushed up", 800 + r.offset_y, 1040 - 434);
    p.parent_y = -50;
    r = sc_panel_place(&p);
    CHECK_EQ("high window: panel pushed down", -50 + r.offset_y, 0);

    p = placement(100, 500);
    p.panel_h = 1041;
    r = sc_panel_place(&p);
    CHECK_EQ("panel taller than the monitor: visible", r.visible, 0);
}

static long long
ink(enum sc_panel_icon icon, unsigned size) {
    uint8_t *alpha = calloc(size * size, 1);
    if (!alpha) {
        return -1;
    }
    sc_panel_icon_render(icon, alpha, size);
    long long sum = 0;
    for (unsigned i = 0; i < size * size; ++i) {
        sum += alpha[i];
    }
    free(alpha);
    return sum;
}

static void
test_icons(void) {
    for (int icon = 0; icon < SC_PANEL_ICON_COUNT; ++icon) {
        long long at24 = ink(icon, 24);
        long long at48 = ink(icon, 48);
        CHECK_EQ("icon has ink at 24 px", at24 > 255, 1);
        CHECK_EQ("icon has ink at 48 px", at48 > 255, 1);
        // the same drawing at twice the size has four times the area
        long long diff = at48 / 4 - at24;
        if (diff < 0) {
            diff = -diff;
        }
        if (diff * 100 > at24 * 6) {
            printf("FAIL test_panel.c:%d icon %d: area at 48 px / 4 = %lld, "
                   "area at 24 px = %lld (difference above 6%%)\n", __LINE__,
                   icon, at48 / 4, at24);
            ++failures;
        }

        uint8_t alpha[24 * 24];
        sc_panel_icon_render(icon, alpha, 24);
        CHECK_EQ("icon corner is empty", alpha[0], 0);
    }

    CHECK_EQ("screen off icon has more ink than screen on",
             ink(SC_PANEL_ICON_SCREEN_OFF, 48)
                 > ink(SC_PANEL_ICON_SCREEN, 48), 1);

    uint8_t bg[40 * 40];
    sc_panel_round_rect_render(bg, 40, 40, 6.f);
    CHECK_EQ("rounded rect corner pixel", bg[0] < 64, 1);
    CHECK_EQ("rounded rect center pixel", bg[20 * 40 + 20], 255);
    CHECK_EQ("rounded rect edge pixel", bg[20 * 40], 255);
}

int main(int argc, char *argv[]) {
    (void) argc;
    (void) argv;

    test_layout_full();
    test_layout_caps();
    test_layout_geometry();
    test_hit();
    test_press_key_button();
    test_press_moves_to_other_button();
    test_press_click_button();
    test_cancel();
    test_paused();
    test_paused_while_pressed();
    test_hidden();
    test_random_sequences();
    test_revision();
    test_placement();
    test_icons();

    if (failures) {
        printf("test_panel: %d checks failed\n", failures);
        return 1;
    }
    printf("test_panel: all checks passed\n");
    return 0;
}
