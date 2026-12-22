#include "panel_model.h"

#include <assert.h>

#include "panel_tokens.h"

enum sc_panel_group {
    SC_PANEL_GROUP_NAV,
    SC_PANEL_GROUP_VOLUME,
    SC_PANEL_GROUP_SYSTEM,
};

static const struct {
    enum sc_panel_button button;
    enum sc_panel_group group;
} PANEL_ORDER[SC_PANEL_BUTTON_COUNT] = {
    { SC_PANEL_BUTTON_BACK, SC_PANEL_GROUP_NAV },
    { SC_PANEL_BUTTON_HOME, SC_PANEL_GROUP_NAV },
    { SC_PANEL_BUTTON_RECENTS, SC_PANEL_GROUP_NAV },
    { SC_PANEL_BUTTON_VOLUME_UP, SC_PANEL_GROUP_VOLUME },
    { SC_PANEL_BUTTON_VOLUME_DOWN, SC_PANEL_GROUP_VOLUME },
    { SC_PANEL_BUTTON_POWER, SC_PANEL_GROUP_SYSTEM },
    { SC_PANEL_BUTTON_SCREEN, SC_PANEL_GROUP_SYSTEM },
    { SC_PANEL_BUTTON_ROTATE, SC_PANEL_GROUP_SYSTEM },
    { SC_PANEL_BUTTON_FULLSCREEN, SC_PANEL_GROUP_SYSTEM },
};

bool
sc_panel_button_visible(enum sc_panel_button button, struct sc_panel_caps caps) {
    switch (button) {
        case SC_PANEL_BUTTON_BACK:
        case SC_PANEL_BUTTON_HOME:
        case SC_PANEL_BUTTON_RECENTS:
        case SC_PANEL_BUTTON_VOLUME_UP:
        case SC_PANEL_BUTTON_VOLUME_DOWN:
        case SC_PANEL_BUTTON_POWER:
            return caps.keys;
        case SC_PANEL_BUTTON_SCREEN:
        case SC_PANEL_BUTTON_ROTATE:
            return caps.control;
        case SC_PANEL_BUTTON_FULLSCREEN:
            return true;
        default:
            assert(!"unknown panel button");

            return false;
    }
}

bool
sc_panel_button_is_key(enum sc_panel_button button) {
    switch (button) {
        case SC_PANEL_BUTTON_BACK:
        case SC_PANEL_BUTTON_HOME:
        case SC_PANEL_BUTTON_RECENTS:
        case SC_PANEL_BUTTON_VOLUME_UP:
        case SC_PANEL_BUTTON_VOLUME_DOWN:
        case SC_PANEL_BUTTON_POWER:
            return true;
        default:
            return false;
    }
}

static inline int32_t
to_px(int32_t dp, float scale) {
    return (int32_t) (dp * scale + 0.5f);
}

static void
add_item(struct sc_panel_layout *layout, enum sc_panel_item_kind kind,
         enum sc_panel_button button, int32_t dp_y, int32_t dp_h,
         float scale) {
    assert(layout->count < SC_PANEL_MAX_ITEMS);
    int32_t top = to_px(dp_y, scale);
    int32_t bottom = to_px(dp_y + dp_h, scale);
    int32_t left = to_px(SC_PANEL_DP_INSET, scale);
    int32_t right = to_px(SC_PANEL_DP_INSET + SC_PANEL_DP_BUTTON, scale);

    struct sc_panel_item *item = &layout->items[layout->count++];
    item->kind = kind;
    item->button = button;
    item->rect.x = left;
    item->rect.y = top;
    item->rect.w = right - left;
    item->rect.h = bottom - top;
}

void
sc_panel_layout_compute(struct sc_panel_layout *layout,
                        struct sc_panel_caps caps, float scale) {
    assert(scale > 0);

    layout->count = 0;

    int32_t y = SC_PANEL_DP_INSET;
    bool first = true;
    enum sc_panel_group group = SC_PANEL_GROUP_NAV;
    for (unsigned i = 0; i < SC_PANEL_BUTTON_COUNT; ++i) {
        enum sc_panel_button button = PANEL_ORDER[i].button;
        if (!sc_panel_button_visible(button, caps)) {
            continue;
        }

        if (!first) {
            y += SC_PANEL_DP_GAP;
            if (PANEL_ORDER[i].group != group) {
                add_item(layout, SC_PANEL_ITEM_SEPARATOR, button, y,
                         SC_PANEL_DP_SEPARATOR, scale);
                y += SC_PANEL_DP_SEPARATOR + SC_PANEL_DP_GAP;
            }
        }
        first = false;
        group = PANEL_ORDER[i].group;

        add_item(layout, SC_PANEL_ITEM_BUTTON, button, y, SC_PANEL_DP_BUTTON,
                 scale);
        y += SC_PANEL_DP_BUTTON;
    }

    layout->width = to_px(SC_PANEL_DP_WIDTH, scale);
    layout->height = to_px(y + SC_PANEL_DP_INSET, scale);
}

int
sc_panel_layout_hit(const struct sc_panel_layout *layout, int32_t x,
                    int32_t y) {
    for (unsigned i = 0; i < layout->count; ++i) {
        const struct sc_panel_item *item = &layout->items[i];
        if (item->kind != SC_PANEL_ITEM_BUTTON) {
            continue;
        }
        const struct sc_panel_rect *r = &item->rect;
        if (x >= r->x && x < r->x + r->w && y >= r->y && y < r->y + r->h) {
            return item->button;
        }
    }

    return SC_PANEL_NO_BUTTON;
}

const struct sc_panel_rect *
sc_panel_layout_button_rect(const struct sc_panel_layout *layout,
                            enum sc_panel_button button) {
    for (unsigned i = 0; i < layout->count; ++i) {
        const struct sc_panel_item *item = &layout->items[i];
        if (item->kind == SC_PANEL_ITEM_BUTTON && item->button == button) {
            return &item->rect;
        }
    }

    return NULL;
}

void
sc_panel_model_init(struct sc_panel_model *m, struct sc_panel_caps caps,
                    float scale) {
    m->caps = caps;
    m->hover = SC_PANEL_NO_BUTTON;
    m->pressed = SC_PANEL_NO_BUTTON;
    m->screen_off = false;
    m->visible = true;
    m->paused = false;
    m->revision = 0;
    sc_panel_layout_compute(&m->layout, caps, scale);
}

void
sc_panel_model_set_scale(struct sc_panel_model *m, float scale) {
    sc_panel_layout_compute(&m->layout, m->caps, scale);
    m->hover = SC_PANEL_NO_BUTTON;
    ++m->revision;
}

void
sc_panel_model_set_screen_off(struct sc_panel_model *m, bool screen_off) {
    if (m->screen_off != screen_off) {
        m->screen_off = screen_off;
        ++m->revision;
    }
}

void
sc_panel_model_set_visible(struct sc_panel_model *m, bool visible) {
    m->visible = visible;
}

void
sc_panel_model_set_paused(struct sc_panel_model *m, bool paused) {
    m->paused = paused;
}

static void
set_hover(struct sc_panel_model *m, int hover) {
    if (m->hover != hover) {
        m->hover = hover;
        ++m->revision;
    }
}

void
sc_panel_model_mouse_move(struct sc_panel_model *m, int32_t x, int32_t y) {
    set_hover(m, sc_panel_layout_hit(&m->layout, x, y));
}

void
sc_panel_model_mouse_leave(struct sc_panel_model *m) {
    set_hover(m, SC_PANEL_NO_BUTTON);
}

bool
sc_panel_model_mouse_down(struct sc_panel_model *m, int32_t x, int32_t y,
                          struct sc_panel_action *action) {
    if (m->pressed != SC_PANEL_NO_BUTTON) {
        return false;
    }

    int button = sc_panel_layout_hit(&m->layout, x, y);
    set_hover(m, button);
    if (button == SC_PANEL_NO_BUTTON || !m->visible) {
        return false;
    }
    if (m->paused && button != SC_PANEL_BUTTON_FULLSCREEN) {
        return false;
    }

    m->pressed = button;
    ++m->revision;
    if (!sc_panel_button_is_key(button)) {
        return false;
    }

    action->button = button;
    action->type = SC_PANEL_ACTION_DOWN;

    return true;
}

bool
sc_panel_model_mouse_up(struct sc_panel_model *m, int32_t x, int32_t y,
                        struct sc_panel_action *action) {
    if (m->pressed == SC_PANEL_NO_BUTTON) {
        return false;
    }

    int button = m->pressed;
    m->pressed = SC_PANEL_NO_BUTTON;
    ++m->revision;

    int hit = sc_panel_layout_hit(&m->layout, x, y);
    set_hover(m, hit);

    if (sc_panel_button_is_key(button)) {
        action->button = button;
        action->type = SC_PANEL_ACTION_UP;

        return true;
    }

    if (hit != button) {
        return false;
    }

    action->button = button;
    action->type = SC_PANEL_ACTION_CLICK;

    return true;
}

bool
sc_panel_model_cancel(struct sc_panel_model *m,
                      struct sc_panel_action *action) {
    m->hover = SC_PANEL_NO_BUTTON;
    ++m->revision;

    if (m->pressed == SC_PANEL_NO_BUTTON) {
        return false;
    }

    int button = m->pressed;
    m->pressed = SC_PANEL_NO_BUTTON;

    if (!sc_panel_button_is_key(button)) {
        return false;
    }

    action->button = button;
    action->type = SC_PANEL_ACTION_UP;

    return true;
}

struct sc_panel_placement
sc_panel_place(const struct sc_panel_placement_params *p) {
    struct sc_panel_placement result = {
        .visible = false,
    };

    if (p->panel_h > p->bounds_h || p->panel_w > p->bounds_w) {
        return result;
    }

    int32_t bounds_right = p->bounds_x + p->bounds_w;
    int32_t right_x = p->parent_x + p->parent_w + p->gap;
    int32_t left_x = p->parent_x - p->gap - p->panel_w;

    if (right_x + p->panel_w <= bounds_right) {
        result.right = true;
        result.offset_x = p->parent_w + p->gap;
    } else if (left_x >= p->bounds_x) {
        result.right = false;
        result.offset_x = -(p->gap + p->panel_w);
    } else {
        return result;
    }

    int32_t y = p->parent_y;
    int32_t bounds_bottom = p->bounds_y + p->bounds_h;
    if (y + p->panel_h > bounds_bottom) {
        y = bounds_bottom - p->panel_h;
    }
    if (y < p->bounds_y) {
        y = p->bounds_y;
    }

    result.visible = true;
    result.offset_y = y - p->parent_y;

    return result;
}
