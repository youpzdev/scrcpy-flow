#ifndef SC_PANEL_MODEL_H
#define SC_PANEL_MODEL_H

#include "common.h"

#include <stdbool.h>
#include <stdint.h>

enum sc_panel_button {
    SC_PANEL_BUTTON_BACK,
    SC_PANEL_BUTTON_HOME,
    SC_PANEL_BUTTON_RECENTS,
    SC_PANEL_BUTTON_VOLUME_UP,
    SC_PANEL_BUTTON_VOLUME_DOWN,
    SC_PANEL_BUTTON_POWER,
    SC_PANEL_BUTTON_SCREEN,
    SC_PANEL_BUTTON_ROTATE,
    SC_PANEL_BUTTON_FULLSCREEN,
    SC_PANEL_BUTTON_COUNT,
};

#define SC_PANEL_NO_BUTTON (-1)

struct sc_panel_caps {
    bool keys;
    bool control;
};

enum sc_panel_item_kind {
    SC_PANEL_ITEM_BUTTON,
    SC_PANEL_ITEM_SEPARATOR,
};

struct sc_panel_rect {
    int32_t x;
    int32_t y;
    int32_t w;
    int32_t h;
};

struct sc_panel_item {
    enum sc_panel_item_kind kind;
    enum sc_panel_button button; // only for SC_PANEL_ITEM_BUTTON
    struct sc_panel_rect rect;
};

#define SC_PANEL_MAX_ITEMS 16

struct sc_panel_layout {
    struct sc_panel_item items[SC_PANEL_MAX_ITEMS];
    unsigned count;
    int32_t width;
    int32_t height;
};

bool
sc_panel_button_visible(enum sc_panel_button button, struct sc_panel_caps caps);

bool
sc_panel_button_is_key(enum sc_panel_button button);

void
sc_panel_layout_compute(struct sc_panel_layout *layout,
                        struct sc_panel_caps caps, float scale);

int
sc_panel_layout_hit(const struct sc_panel_layout *layout, int32_t x,
                    int32_t y);

const struct sc_panel_rect *
sc_panel_layout_button_rect(const struct sc_panel_layout *layout,
                            enum sc_panel_button button);

enum sc_panel_action_type {
    SC_PANEL_ACTION_DOWN, // key buttons: the press
    SC_PANEL_ACTION_UP, // key buttons: the release, always sent after a DOWN
    SC_PANEL_ACTION_CLICK, // other buttons: released over the pressed button
};

struct sc_panel_action {
    enum sc_panel_button button;
    enum sc_panel_action_type type;
};

struct sc_panel_model {
    struct sc_panel_layout layout;
    struct sc_panel_caps caps;
    int hover; // enum sc_panel_button or SC_PANEL_NO_BUTTON
    int pressed; // enum sc_panel_button or SC_PANEL_NO_BUTTON
    bool screen_off;
    bool visible; // a hidden panel ignores the presses still in the queue
    bool paused; // the device does not receive presses while paused
    unsigned revision;
};

void
sc_panel_model_init(struct sc_panel_model *m, struct sc_panel_caps caps,
                    float scale);

void
sc_panel_model_set_scale(struct sc_panel_model *m, float scale);

void
sc_panel_model_set_screen_off(struct sc_panel_model *m, bool screen_off);

void
sc_panel_model_set_visible(struct sc_panel_model *m, bool visible);

void
sc_panel_model_set_paused(struct sc_panel_model *m, bool paused);

void
sc_panel_model_mouse_move(struct sc_panel_model *m, int32_t x, int32_t y);

void
sc_panel_model_mouse_leave(struct sc_panel_model *m);

bool
sc_panel_model_mouse_down(struct sc_panel_model *m, int32_t x, int32_t y,
                          struct sc_panel_action *action);

bool
sc_panel_model_mouse_up(struct sc_panel_model *m, int32_t x, int32_t y,
                        struct sc_panel_action *action);

bool
sc_panel_model_cancel(struct sc_panel_model *m, struct sc_panel_action *action);

struct sc_panel_placement_params {
    int32_t parent_x;
    int32_t parent_y;
    int32_t parent_w;
    int32_t parent_h;
    int32_t panel_w;
    int32_t panel_h;
    int32_t gap;
    int32_t bounds_x;
    int32_t bounds_y;
    int32_t bounds_w;
    int32_t bounds_h;
};

struct sc_panel_placement {
    bool visible;
    bool right; // the panel is on the right of the video window
    int32_t offset_x;
    int32_t offset_y;
};

struct sc_panel_placement
sc_panel_place(const struct sc_panel_placement_params *p);

#endif
