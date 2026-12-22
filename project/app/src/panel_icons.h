#ifndef SC_PANEL_ICONS_H
#define SC_PANEL_ICONS_H

#include "common.h"

#include <stdint.h>

#include "panel_model.h"

enum sc_panel_icon {
    SC_PANEL_ICON_BACK,
    SC_PANEL_ICON_HOME,
    SC_PANEL_ICON_RECENTS,
    SC_PANEL_ICON_VOLUME_UP,
    SC_PANEL_ICON_VOLUME_DOWN,
    SC_PANEL_ICON_POWER,
    SC_PANEL_ICON_SCREEN,
    SC_PANEL_ICON_SCREEN_OFF,
    SC_PANEL_ICON_ROTATE,
    SC_PANEL_ICON_FULLSCREEN,
    SC_PANEL_ICON_COUNT,
};

enum sc_panel_icon
sc_panel_icon_for_button(enum sc_panel_button button, bool screen_off);

void
sc_panel_icon_render(enum sc_panel_icon icon, uint8_t *alpha, unsigned size);

void
sc_panel_round_rect_render(uint8_t *alpha, unsigned w, unsigned h,
                           float radius);

#endif
