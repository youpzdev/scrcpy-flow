#include "panel_icons.h"

#include <assert.h>
#include <math.h>

#define ICON_GRID 24.f
#define STROKE 1.f // half width on the grid
#define PI_F 3.14159265f

struct vec {
    float x;
    float y;
};

static float
dist_segment(struct vec p, struct vec a, struct vec b) {
    float abx = b.x - a.x;
    float aby = b.y - a.y;
    float apx = p.x - a.x;
    float apy = p.y - a.y;
    float len2 = abx * abx + aby * aby;
    float t = len2 > 0 ? (apx * abx + apy * aby) / len2 : 0;
    t = t < 0 ? 0 : (t > 1 ? 1 : t);
    float dx = apx - t * abx;
    float dy = apy - t * aby;

    return sqrtf(dx * dx + dy * dy);
}

static float
sd_segment(struct vec p, float x0, float y0, float x1, float y1) {
    struct vec a = {x0, y0};
    struct vec b = {x1, y1};

    return dist_segment(p, a, b) - STROKE;
}

static float
sd_arc(struct vec p, float cx, float cy, float r, float a0, float a1) {
    float dx = p.x - cx;
    float dy = p.y - cy;
    float angle = atan2f(dy, dx) * 180.f / PI_F;
    while (angle < a0) {
        angle += 360.f;
    }
    if (angle <= a1) {
        return fabsf(sqrtf(dx * dx + dy * dy) - r) - STROKE;
    }

    struct vec s = {cx + r * cosf(a0 * PI_F / 180.f),
                    cy + r * sinf(a0 * PI_F / 180.f)};
    struct vec e = {cx + r * cosf(a1 * PI_F / 180.f),
                    cy + r * sinf(a1 * PI_F / 180.f)};
    float ds = sqrtf((p.x - s.x) * (p.x - s.x) + (p.y - s.y) * (p.y - s.y));
    float de = sqrtf((p.x - e.x) * (p.x - e.x) + (p.y - e.y) * (p.y - e.y));

    return (ds < de ? ds : de) - STROKE;
}

static float
sd_ring(struct vec p, float cx, float cy, float r) {
    float dx = p.x - cx;
    float dy = p.y - cy;

    return fabsf(sqrtf(dx * dx + dy * dy) - r) - STROKE;
}

static float
sd_round_rect(struct vec p, float x0, float y0, float x1, float y1, float r) {
    float hx = (x1 - x0) / 2.f;
    float hy = (y1 - y0) / 2.f;
    float qx = fabsf(p.x - (x0 + hx)) - (hx - r);
    float qy = fabsf(p.y - (y0 + hy)) - (hy - r);
    float ox = qx > 0 ? qx : 0;
    float oy = qy > 0 ? qy : 0;
    float inner = qx > qy ? qx : qy;

    return sqrtf(ox * ox + oy * oy) + (inner < 0 ? inner : 0) - r;
}

static float
sd_round_rect_stroke(struct vec p, float x0, float y0, float x1, float y1,
                     float r) {
    return fabsf(sd_round_rect(p, x0, y0, x1, y1, r)) - STROKE;
}

static float
sd_polygon(struct vec p, const struct vec *pts, unsigned n, bool fill) {
    float d = 1e9f;
    bool inside = false;
    for (unsigned i = 0, j = n - 1; i < n; j = i++) {
        float e = dist_segment(p, pts[j], pts[i]);
        if (e < d) {
            d = e;
        }
        if ((pts[i].y > p.y) != (pts[j].y > p.y)
                && p.x < (pts[j].x - pts[i].x) * (p.y - pts[i].y)
                         / (pts[j].y - pts[i].y) + pts[i].x) {
            inside = !inside;
        }
    }
    if (fill) {
        return inside ? -d : d;
    }

    return d - STROKE;
}

static float
min_f(float a, float b) {
    return a < b ? a : b;
}

static float
sd_speaker(struct vec p) {
    static const struct vec pts[] = {
        {3, 9.5f}, {7, 9.5f}, {12, 5}, {12, 19}, {7, 14.5f}, {3, 14.5f},
    };

    return sd_polygon(p, pts, ARRAY_LEN(pts), true);
}

static float
sd_icon(enum sc_panel_icon icon, struct vec p) {
    switch (icon) {
        case SC_PANEL_ICON_BACK: {
            static const struct vec pts[] = {
                {17, 5.5f}, {7, 12}, {17, 18.5f},
            };

            return sd_polygon(p, pts, ARRAY_LEN(pts), false);
        }
        case SC_PANEL_ICON_HOME:
            return sd_ring(p, 12, 12, 7);
        case SC_PANEL_ICON_RECENTS:
            return sd_round_rect_stroke(p, 5.5f, 5.5f, 18.5f, 18.5f, 2.5f);
        case SC_PANEL_ICON_VOLUME_UP:
            return min_f(min_f(sd_speaker(p),
                               sd_segment(p, 15.5f, 12, 21.5f, 12)),
                         sd_segment(p, 18.5f, 9, 18.5f, 15));
        case SC_PANEL_ICON_VOLUME_DOWN:
            return min_f(sd_speaker(p), sd_segment(p, 15.5f, 12, 21.5f, 12));
        case SC_PANEL_ICON_POWER:
            return min_f(sd_arc(p, 12, 13, 7.5f, -55, 235),
                         sd_segment(p, 12, 4, 12, 12));
        case SC_PANEL_ICON_SCREEN:
        case SC_PANEL_ICON_SCREEN_OFF: {
            float d = min_f(sd_round_rect_stroke(p, 3.5f, 4.5f, 20.5f, 16.5f,
                                                 2),
                            min_f(sd_segment(p, 12, 16.5f, 12, 20),
                                  sd_segment(p, 8, 20, 16, 20)));
            if (icon == SC_PANEL_ICON_SCREEN_OFF) {
                d = min_f(d, sd_segment(p, 4, 3, 20, 21));
            }

            return d;
        }
        case SC_PANEL_ICON_ROTATE: {
            static const struct vec head[] = {
                {11.3f, 4.3f}, {9.6f, 8.8f}, {6.6f, 3.6f},
            };

            return min_f(sd_arc(p, 12, 12, 7, -30, 240),
                         sd_polygon(p, head, ARRAY_LEN(head), true));
        }
        case SC_PANEL_ICON_FULLSCREEN: {
            float d = 1e9f;
            static const float c[4][6] = {
                {4, 9, 4, 4, 9, 4},
                {15, 4, 20, 4, 20, 9},
                {4, 15, 4, 20, 9, 20},
                {20, 15, 20, 20, 15, 20},
            };
            for (unsigned i = 0; i < 4; ++i) {
                d = min_f(d, sd_segment(p, c[i][0], c[i][1], c[i][2], c[i][3]));
                d = min_f(d, sd_segment(p, c[i][2], c[i][3], c[i][4], c[i][5]));
            }

            return d;
        }
        default:
            assert(!"unknown panel icon");

            return 1e9f;
    }
}

static uint8_t
coverage(float distance_px) {
    float c = 0.5f - distance_px;
    c = c < 0 ? 0 : (c > 1 ? 1 : c);

    return (uint8_t) (c * 255.f + 0.5f);
}

enum sc_panel_icon
sc_panel_icon_for_button(enum sc_panel_button button, bool screen_off) {
    switch (button) {
        case SC_PANEL_BUTTON_BACK:
            return SC_PANEL_ICON_BACK;
        case SC_PANEL_BUTTON_HOME:
            return SC_PANEL_ICON_HOME;
        case SC_PANEL_BUTTON_RECENTS:
            return SC_PANEL_ICON_RECENTS;
        case SC_PANEL_BUTTON_VOLUME_UP:
            return SC_PANEL_ICON_VOLUME_UP;
        case SC_PANEL_BUTTON_VOLUME_DOWN:
            return SC_PANEL_ICON_VOLUME_DOWN;
        case SC_PANEL_BUTTON_POWER:
            return SC_PANEL_ICON_POWER;
        case SC_PANEL_BUTTON_SCREEN:
            return screen_off ? SC_PANEL_ICON_SCREEN_OFF : SC_PANEL_ICON_SCREEN;
        case SC_PANEL_BUTTON_ROTATE:
            return SC_PANEL_ICON_ROTATE;
        case SC_PANEL_BUTTON_FULLSCREEN:
            return SC_PANEL_ICON_FULLSCREEN;
        default:
            assert(!"unknown panel button");

            return SC_PANEL_ICON_BACK;
    }
}

void
sc_panel_icon_render(enum sc_panel_icon icon, uint8_t *alpha, unsigned size) {
    assert(size);
    float px = ICON_GRID / size; // grid units per pixel
    for (unsigned y = 0; y < size; ++y) {
        for (unsigned x = 0; x < size; ++x) {
            struct vec p = {(x + 0.5f) * px, (y + 0.5f) * px};
            alpha[y * size + x] = coverage(sd_icon(icon, p) / px);
        }
    }
}

void
sc_panel_round_rect_render(uint8_t *alpha, unsigned w, unsigned h,
                           float radius) {
    for (unsigned y = 0; y < h; ++y) {
        for (unsigned x = 0; x < w; ++x) {
            struct vec p = {x + 0.5f, y + 0.5f};
            alpha[y * w + x] = coverage(sd_round_rect(p, 0, 0, w, h, radius));
        }
    }
}
