#ifndef SC_PANEL_TOKENS_H
#define SC_PANEL_TOKENS_H

#define SC_PANEL_COLOR_BG      0x14161A
#define SC_PANEL_COLOR_RAISED  0x23272D
#define SC_PANEL_COLOR_LINE    0x2D3239
#define SC_PANEL_COLOR_TEXT1   0xE6E8EB
#define SC_PANEL_COLOR_TEXT2   0xA3A9B2
#define SC_PANEL_COLOR_ACCENT  0x4E9BFF
#define SC_PANEL_COLOR_ON_ACCENT 0x0B1220

// все в dp, на 100% это обычные пиксели
#define SC_PANEL_DP_BUTTON 40
#define SC_PANEL_DP_ICON 24
#define SC_PANEL_DP_RADIUS 6
#define SC_PANEL_DP_INSET 8 // space2: panel edge to button, top and bottom
#define SC_PANEL_DP_GAP 4 // space1: between buttons
#define SC_PANEL_DP_SEPARATOR 9 // row of a separator, the line is centered
#define SC_PANEL_DP_WIDTH (SC_PANEL_DP_BUTTON + 2 * SC_PANEL_DP_INSET)
#define SC_PANEL_DP_WINDOW_GAP 8 // video window edge to panel

#endif
