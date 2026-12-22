#ifndef SC_PANEL_H
#define SC_PANEL_H

#include "common.h"

#include <stdbool.h>
#include <stdint.h>
#include <SDL3/SDL.h>

#include "panel_icons.h"
#include "panel_model.h"
#include "panel_tooltip.h"

struct sc_panel_callbacks {
    void (*on_action)(void *userdata, const struct sc_panel_action *action);
};

// отдельное окно сбоку, видео не трогает и фокус не пиздит
struct sc_panel {
    SDL_Window *parent;
    SDL_Window *window;
    SDL_Renderer *renderer;

    struct sc_panel_model model;
    struct sc_panel_callbacks cbs;
    void *cbs_userdata;

    struct sc_panel_tooltip tooltip;
    int tooltip_button; // button waiting for its tooltip, or SC_PANEL_NO_BUTTON
    SDL_TimerID tooltip_timer;
    uint32_t tooltip_generation;

    SDL_Texture *icons[SC_PANEL_ICON_COUNT];
    SDL_Texture *button_bg;

    float scale; // physical pixels per dp
    float density; // physical pixels per window unit
    bool shown;
    bool disabled;
    bool right;
    int32_t offset_x;
    int32_t offset_y;
    unsigned drawn_revision;
};

bool
sc_panel_init(struct sc_panel *panel, SDL_Window *parent,
              struct sc_panel_caps caps, bool screen_off,
              const struct sc_panel_callbacks *cbs, void *cbs_userdata);

void
sc_panel_destroy(struct sc_panel *panel);

bool
sc_panel_handle_event(struct sc_panel *panel, const SDL_Event *event);

void
sc_panel_set_paused(struct sc_panel *panel, bool paused);

void
sc_panel_set_screen_off(struct sc_panel *panel, bool screen_off);

void
sc_panel_disable(struct sc_panel *panel);

bool
sc_panel_set_scale(struct sc_panel *panel, float scale);

void
sc_panel_update(struct sc_panel *panel);

void
sc_panel_on_tooltip_timer(struct sc_panel *panel, uint32_t generation);

#endif
