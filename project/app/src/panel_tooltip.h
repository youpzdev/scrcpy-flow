#ifndef SC_PANEL_TOOLTIP_H
#define SC_PANEL_TOOLTIP_H

#include "common.h"

#include <stdbool.h>
#include <SDL3/SDL_video.h>

#include "panel_model.h"

struct sc_panel_tooltip {
    void *owner; // HWND of the panel window
    void *tip; // HWND of the tooltip control
    bool shown;
};

bool
sc_panel_tooltip_init(struct sc_panel_tooltip *tt, SDL_Window *panel_window);

void
sc_panel_tooltip_destroy(struct sc_panel_tooltip *tt);

void
sc_panel_tooltip_show(struct sc_panel_tooltip *tt, const char *text,
                      struct sc_panel_rect button, int32_t panel_width,
                      bool panel_on_right);

void
sc_panel_tooltip_hide(struct sc_panel_tooltip *tt);

#endif
