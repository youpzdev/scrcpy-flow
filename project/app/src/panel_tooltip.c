#include "panel_tooltip.h"

#ifdef _WIN32

# include <assert.h>
# include <stdlib.h>
# include <string.h>
// winsock2.h must never be included AFTER windows.h
# include <winsock2.h>
# include <windows.h>
# include <commctrl.h>

# include "util/log.h"

# define SC_TOOLTIP_MARGIN 6

typedef BOOL (WINAPI *init_common_controls_fn)(const INITCOMMONCONTROLSEX *);

static bool
register_tooltip_class(void) {
    HMODULE module = LoadLibraryW(L"comctl32.dll");
    if (!module) {
        LOGE("Could not load comctl32.dll: error %lu", GetLastError());

        return false;
    }

    init_common_controls_fn init = (init_common_controls_fn)
        (void *) GetProcAddress(module, "InitCommonControlsEx");
    if (!init) {
        LOGE("Could not find InitCommonControlsEx: error %lu", GetLastError());

        return false;
    }

    INITCOMMONCONTROLSEX icc = {
        .dwSize = sizeof(icc),
        .dwICC = ICC_BAR_CLASSES,
    };
    if (!init(&icc)) {
        LOGE("Could not register the tooltip window class");

        return false;
    }

    return true;
}

static void
fill_tool_info(const struct sc_panel_tooltip *tt, TTTOOLINFOW *ti,
               wchar_t *text) {
    memset(ti, 0, sizeof(*ti));
    ti->cbSize = TTTOOLINFOW_V1_SIZE;
    ti->uFlags = TTF_TRACK | TTF_ABSOLUTE;
    ti->hwnd = tt->owner;
    ti->uId = 1;
    ti->lpszText = text;
}

bool
sc_panel_tooltip_init(struct sc_panel_tooltip *tt, SDL_Window *panel_window) {
    tt->owner = NULL;
    tt->tip = NULL;
    tt->shown = false;

    SDL_PropertiesID props = SDL_GetWindowProperties(panel_window);
    HWND owner = SDL_GetPointerProperty(props, SDL_PROP_WINDOW_WIN32_HWND_POINTER,
                                        NULL);
    if (!owner) {
        LOGE("Could not get the panel window handle: %s", SDL_GetError());

        return false;
    }

    if (!register_tooltip_class()) {
        return false;
    }

    HWND tip = CreateWindowExW(WS_EX_TOPMOST, L"tooltips_class32", NULL,
                               WS_POPUP | TTS_NOPREFIX | TTS_ALWAYSTIP,
                               CW_USEDEFAULT, CW_USEDEFAULT, CW_USEDEFAULT,
                               CW_USEDEFAULT, owner, NULL, NULL, NULL);
    if (!tip) {
        LOGE("Could not create the tooltip window: error %lu", GetLastError());

        return false;
    }

    tt->owner = owner;
    tt->tip = tip;

    wchar_t empty[] = L"";
    TTTOOLINFOW ti;
    fill_tool_info(tt, &ti, empty);
    if (!SendMessageW(tip, TTM_ADDTOOLW, 0, (LPARAM) &ti)) {
        LOGE("Could not add the tooltip tool");
        DestroyWindow(tip);
        tt->tip = NULL;

        return false;
    }

    return true;
}

void
sc_panel_tooltip_destroy(struct sc_panel_tooltip *tt) {
    if (tt->tip) {
        DestroyWindow(tt->tip);
        tt->tip = NULL;
    }
    tt->shown = false;
}

void
sc_panel_tooltip_hide(struct sc_panel_tooltip *tt) {
    if (!tt->tip || !tt->shown) {
        return;
    }

    wchar_t empty[] = L"";
    TTTOOLINFOW ti;
    fill_tool_info(tt, &ti, empty);
    SendMessageW(tt->tip, TTM_TRACKACTIVATE, FALSE, (LPARAM) &ti);
    tt->shown = false;
}

void
sc_panel_tooltip_show(struct sc_panel_tooltip *tt, const char *text,
                      struct sc_panel_rect button, int32_t panel_width,
                      bool panel_on_right) {
    assert(tt->tip);

    wchar_t wtext[64];
    int len = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, text, -1,
                                  wtext, ARRAY_LEN(wtext));
    if (!len) {
        LOGE("Could not convert the tooltip text \"%s\": error %lu", text,
             GetLastError());

        return;
    }

    sc_panel_tooltip_hide(tt);

    TTTOOLINFOW ti;
    fill_tool_info(tt, &ti, wtext);
    SendMessageW(tt->tip, TTM_UPDATETIPTEXTW, 0, (LPARAM) &ti);

    POINT origin = {0, 0};
    if (!ClientToScreen(tt->owner, &origin)) {
        LOGE("Could not convert the panel origin: error %lu", GetLastError());

        return;
    }

    SendMessageW(tt->tip, TTM_TRACKPOSITION, 0, MAKELPARAM(-32000 & 0xFFFF, 0));
    SendMessageW(tt->tip, TTM_TRACKACTIVATE, TRUE, (LPARAM) &ti);
    tt->shown = true;
    RECT bubble;
    if (!GetWindowRect(tt->tip, &bubble)) {
        LOGE("Could not get the tooltip size: error %lu", GetLastError());
        sc_panel_tooltip_hide(tt);

        return;
    }
    int bubble_w = bubble.right - bubble.left;
    int bubble_h = bubble.bottom - bubble.top;

    int x = panel_on_right ? origin.x + panel_width + SC_TOOLTIP_MARGIN
                           : origin.x - bubble_w - SC_TOOLTIP_MARGIN;
    int y = origin.y + button.y + button.h / 2 - bubble_h / 2;

    HMONITOR monitor = MonitorFromWindow(tt->owner, MONITOR_DEFAULTTONEAREST);
    MONITORINFO mi = {.cbSize = sizeof(mi)};
    if (GetMonitorInfoW(monitor, &mi)) {
        if (x + bubble_w > mi.rcWork.right) {
            x = mi.rcWork.right - bubble_w;
        }
        if (x < mi.rcWork.left) {
            x = mi.rcWork.left;
        }
        if (y + bubble_h > mi.rcWork.bottom) {
            y = mi.rcWork.bottom - bubble_h;
        }
        if (y < mi.rcWork.top) {
            y = mi.rcWork.top;
        }
    } else {
        LOGW("Could not get the monitor of the panel: error %lu",
             GetLastError());
    }

    SendMessageW(tt->tip, TTM_TRACKPOSITION, 0, MAKELPARAM(x, y));
}

#else

bool
sc_panel_tooltip_init(struct sc_panel_tooltip *tt, SDL_Window *panel_window) {
    (void) panel_window;
    tt->owner = NULL;
    tt->tip = NULL;
    tt->shown = false;

    return true;
}

void
sc_panel_tooltip_destroy(struct sc_panel_tooltip *tt) {
    (void) tt;
}

void
sc_panel_tooltip_show(struct sc_panel_tooltip *tt, const char *text,
                      struct sc_panel_rect button, int32_t panel_width,
                      bool panel_on_right) {
    (void) tt;
    (void) text;
    (void) button;
    (void) panel_width;
    (void) panel_on_right;
}

void
sc_panel_tooltip_hide(struct sc_panel_tooltip *tt) {
    (void) tt;
}

#endif
