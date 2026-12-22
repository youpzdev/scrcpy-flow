#include "panel.h"

#include <assert.h>
#include <math.h>
#include <stdlib.h>

#include "events.h"
#include "panel_tokens.h"
#include "util/log.h"

#define SC_PANEL_TOOLTIP_DELAY_MS 500

static const char *const BUTTON_TEXT[SC_PANEL_BUTTON_COUNT] = {
    [SC_PANEL_BUTTON_BACK] = "Back",
    [SC_PANEL_BUTTON_HOME] = "Home",
    [SC_PANEL_BUTTON_RECENTS] = "Recent apps",
    [SC_PANEL_BUTTON_VOLUME_UP] = "Volume up",
    [SC_PANEL_BUTTON_VOLUME_DOWN] = "Volume down",
    [SC_PANEL_BUTTON_POWER] = "Power",
    [SC_PANEL_BUTTON_SCREEN] = "Turn device screen off",
    [SC_PANEL_BUTTON_ROTATE] = "Rotate device",
    [SC_PANEL_BUTTON_FULLSCREEN] = "Fullscreen",
};

static const char *const SCREEN_ON_TEXT = "Turn device screen on";

static inline int32_t
to_px(int32_t dp, float scale) {
    return (int32_t) (dp * scale + 0.5f);
}

static inline uint8_t
red(uint32_t color) {
    return (color >> 16) & 0xFF;
}

static inline uint8_t
green(uint32_t color) {
    return (color >> 8) & 0xFF;
}

static inline uint8_t
blue(uint32_t color) {
    return color & 0xFF;
}

static void
dispatch(struct sc_panel *panel, const struct sc_panel_action *action) {
    LOGD("Panel action: button=%d type=%d", action->button, action->type);
    panel->cbs.on_action(panel->cbs_userdata, action);
}

static void
destroy_textures(struct sc_panel *panel) {
    for (unsigned i = 0; i < SC_PANEL_ICON_COUNT; ++i) {
        if (panel->icons[i]) {
            SDL_DestroyTexture(panel->icons[i]);
            panel->icons[i] = NULL;
        }
    }
    if (panel->button_bg) {
        SDL_DestroyTexture(panel->button_bg);
        panel->button_bg = NULL;
    }
}

static SDL_Texture *
create_mask_texture(SDL_Renderer *renderer, const uint8_t *alpha, int w,
                    int h) {
    uint8_t *rgba = malloc((size_t) w * h * 4);
    if (!rgba) {
        LOG_OOM();

        return NULL;
    }
    for (int i = 0; i < w * h; ++i) {
        rgba[i * 4] = 0xFF;
        rgba[i * 4 + 1] = 0xFF;
        rgba[i * 4 + 2] = 0xFF;
        rgba[i * 4 + 3] = alpha[i];
    }

    SDL_Texture *texture = SDL_CreateTexture(renderer, SDL_PIXELFORMAT_RGBA32,
                                             SDL_TEXTUREACCESS_STATIC, w, h);
    if (!texture) {
        LOGE("Could not create panel texture %dx%d: %s", w, h, SDL_GetError());
        free(rgba);

        return NULL;
    }

    bool ok = SDL_UpdateTexture(texture, NULL, rgba, w * 4)
           && SDL_SetTextureBlendMode(texture, SDL_BLENDMODE_BLEND);
    free(rgba);
    if (!ok) {
        LOGE("Could not fill panel texture %dx%d: %s", w, h, SDL_GetError());
        SDL_DestroyTexture(texture);

        return NULL;
    }

    return texture;
}

static bool
create_textures(struct sc_panel *panel) {
    destroy_textures(panel);

    int icon_px = to_px(SC_PANEL_DP_ICON, panel->scale);
    uint8_t *alpha = malloc((size_t) icon_px * icon_px);
    if (!alpha) {
        LOG_OOM();

        return false;
    }

    for (unsigned i = 0; i < SC_PANEL_ICON_COUNT; ++i) {
        sc_panel_icon_render(i, alpha, icon_px);
        panel->icons[i] =
            create_mask_texture(panel->renderer, alpha, icon_px, icon_px);
        if (!panel->icons[i]) {
            free(alpha);
            destroy_textures(panel);

            return false;
        }
    }
    free(alpha);

    int w = to_px(SC_PANEL_DP_BUTTON, panel->scale);
    alpha = malloc((size_t) w * w);
    if (!alpha) {
        LOG_OOM();
        destroy_textures(panel);

        return false;
    }
    sc_panel_round_rect_render(alpha, w, w,
                               SC_PANEL_DP_RADIUS * panel->scale);
    panel->button_bg = create_mask_texture(panel->renderer, alpha, w, w);
    free(alpha);
    if (!panel->button_bg) {
        destroy_textures(panel);

        return false;
    }

    return true;
}

static void
set_color(SDL_Renderer *renderer, uint32_t color) {
    SDL_SetRenderDrawColor(renderer, red(color), green(color), blue(color),
                           255);
}

static void
draw_mask(struct sc_panel *panel, SDL_Texture *texture,
          const SDL_FRect *rect, uint32_t color, uint8_t alpha) {
    SDL_SetTextureColorMod(texture, red(color), green(color), blue(color));
    SDL_SetTextureAlphaMod(texture, alpha);
    if (!SDL_RenderTexture(panel->renderer, texture, NULL, rect)) {
        LOGE("Could not render panel texture: %s", SDL_GetError());
    }
}

static void
render(struct sc_panel *panel) {
    struct sc_panel_model *m = &panel->model;
    SDL_Renderer *renderer = panel->renderer;
    int line = MAX(1, (int) (panel->scale + 0.5f));

    set_color(renderer, SC_PANEL_COLOR_BG);
    SDL_RenderClear(renderer);

    int edge_x = panel->right ? 0 : m->layout.width - line;
    SDL_FRect edge = {edge_x, 0, line, m->layout.height};
    set_color(renderer, SC_PANEL_COLOR_LINE);
    SDL_RenderFillRect(renderer, &edge);

    for (unsigned i = 0; i < m->layout.count; ++i) {
        const struct sc_panel_item *item = &m->layout.items[i];
        const struct sc_panel_rect *r = &item->rect;

        if (item->kind == SC_PANEL_ITEM_SEPARATOR) {
            int inset = to_px(SC_PANEL_DP_INSET * 2, panel->scale);
            SDL_FRect sep = {inset, r->y + (r->h - line) / 2,
                             m->layout.width - 2 * inset, line};
            set_color(renderer, SC_PANEL_COLOR_LINE);
            SDL_RenderFillRect(renderer, &sep);
            continue;
        }

        bool active = item->button == SC_PANEL_BUTTON_SCREEN && m->screen_off;
        bool hover = m->hover == (int) item->button;
        bool pressed = hover && m->pressed == (int) item->button;

        uint32_t icon_color = SC_PANEL_COLOR_TEXT2;
        SDL_FRect rect = {r->x, r->y, r->w, r->h};
        if (active) {
            uint8_t alpha = pressed ? 170 : (hover ? 215 : 255);
            draw_mask(panel, panel->button_bg, &rect, SC_PANEL_COLOR_ACCENT,
                      alpha);
            icon_color = SC_PANEL_COLOR_ON_ACCENT;
        } else if (pressed) {
            draw_mask(panel, panel->button_bg, &rect, SC_PANEL_COLOR_LINE,
                      255);
            icon_color = SC_PANEL_COLOR_TEXT1;
        } else if (hover) {
            draw_mask(panel, panel->button_bg, &rect, SC_PANEL_COLOR_RAISED,
                      255);
            icon_color = SC_PANEL_COLOR_TEXT1;
        }

        enum sc_panel_icon icon =
            sc_panel_icon_for_button(item->button, m->screen_off);
        int icon_px = to_px(SC_PANEL_DP_ICON, panel->scale);
        SDL_FRect icon_rect = {r->x + (r->w - icon_px) / 2,
                               r->y + (r->h - icon_px) / 2, icon_px, icon_px};
        draw_mask(panel, panel->icons[icon], &icon_rect, icon_color, 255);
    }

    if (!SDL_RenderPresent(renderer)) {
        LOGE("Could not present the panel: %s", SDL_GetError());
    }
    panel->drawn_revision = m->revision;
}

static void
render_if_changed(struct sc_panel *panel) {
    if (panel->shown && panel->drawn_revision != panel->model.revision) {
        render(panel);
    }
}

static void
cancel_tooltip(struct sc_panel *panel) {
    ++panel->tooltip_generation;
    panel->tooltip_button = SC_PANEL_NO_BUTTON;
    if (panel->tooltip_timer) {
        SDL_RemoveTimer(panel->tooltip_timer);
        panel->tooltip_timer = 0;
    }
    sc_panel_tooltip_hide(&panel->tooltip);
}

static Uint32 SDLCALL
tooltip_timer_callback(void *userdata, SDL_TimerID id, Uint32 interval) {
    (void) id;
    (void) interval;

    SDL_Event event = {
        .user = {
            .type = SC_EVENT_PANEL_TOOLTIP,
            .code = (Sint32) (uintptr_t) userdata,
        },
    };
    if (!SDL_PushEvent(&event)) {
        LOGE("Could not post SC_EVENT_PANEL_TOOLTIP event: %s", SDL_GetError());
    }
    return 0; // do not repeat
}

static void
start_tooltip_timer(struct sc_panel *panel, int button) {
    cancel_tooltip(panel);
    if (button == SC_PANEL_NO_BUTTON) {
        return;
    }

    panel->tooltip_button = button;
    panel->tooltip_timer =
        SDL_AddTimer(SC_PANEL_TOOLTIP_DELAY_MS, tooltip_timer_callback,
                     (void *) (uintptr_t) panel->tooltip_generation);
    if (!panel->tooltip_timer) {
        LOGE("Could not start the tooltip timer: %s", SDL_GetError());
    }
}

void
sc_panel_on_tooltip_timer(struct sc_panel *panel, uint32_t generation) {
    panel->tooltip_timer = 0;
    if (generation != panel->tooltip_generation
            || panel->tooltip_button == SC_PANEL_NO_BUTTON
            || !panel->shown) {
        return;
    }

    enum sc_panel_button button = panel->tooltip_button;
    const struct sc_panel_rect *rect =
        sc_panel_layout_button_rect(&panel->model.layout, button);
    if (!rect) {
        LOGE("Tooltip for the button %d, which is not in the layout", button);

        return;
    }

    const char *text = BUTTON_TEXT[button];
    if (button == SC_PANEL_BUTTON_SCREEN && panel->model.screen_off) {
        text = SCREEN_ON_TEXT;
    }
    sc_panel_tooltip_show(&panel->tooltip, text, *rect,
                          panel->model.layout.width, panel->right);
}

static void
release_pressed(struct sc_panel *panel) {
    struct sc_panel_action action;
    if (sc_panel_model_cancel(&panel->model, &action)) {
        dispatch(panel, &action);
    }
}

static void
hide_window(struct sc_panel *panel) {
    sc_panel_model_set_visible(&panel->model, false);
    cancel_tooltip(panel);
    release_pressed(panel);
    if (panel->shown) {
        if (!SDL_HideWindow(panel->window)) {
            LOGE("Could not hide the panel: %s", SDL_GetError());
        }
        panel->shown = false;
        LOGD("Panel hidden");
    }
}

bool
sc_panel_set_scale(struct sc_panel *panel, float scale) {
    assert(scale > 0);

    float density = SDL_GetWindowPixelDensity(panel->parent);
    if (density <= 0) {
        LOGE("Could not get the pixel density of the video window: %s",
             SDL_GetError());

        return false;
    }

    panel->scale = scale;
    panel->density = density;
    sc_panel_model_set_scale(&panel->model, scale);

    int w = (int) ceilf(panel->model.layout.width / density);
    int h = (int) ceilf(panel->model.layout.height / density);
    if (!SDL_SetWindowSize(panel->window, w, h)) {
        LOGE("Could not resize the panel to %dx%d: %s", w, h, SDL_GetError());

        return false;
    }

    if (!create_textures(panel)) {
        return false;
    }

    LOGD("Panel scale=%.2f density=%.2f window=%dx%d pixels=%dx%d", scale,
         density, w, h, panel->model.layout.width, panel->model.layout.height);
    render_if_changed(panel);

    return true;
}

void
sc_panel_update(struct sc_panel *panel) {
    if (panel->disabled) {
        hide_window(panel);

        return;
    }

    SDL_WindowFlags flags = SDL_GetWindowFlags(panel->parent);
    if (flags & (SDL_WINDOW_HIDDEN | SDL_WINDOW_MINIMIZED
                 | SDL_WINDOW_FULLSCREEN)) {
        hide_window(panel);

        return;
    }

    float scale = SDL_GetWindowDisplayScale(panel->parent);
    if (scale <= 0) {
        LOGE("Could not get the display scale of the video window: %s",
             SDL_GetError());
        hide_window(panel);

        return;
    }
    if (fabsf(scale - panel->scale) > 0.001f) {
        if (!sc_panel_set_scale(panel, scale)) {
            panel->scale = 0; // не взлетело, пусть в следующий раз ебется заново
            hide_window(panel);

            return;
        }
    }

    SDL_DisplayID display = SDL_GetDisplayForWindow(panel->parent);
    SDL_Rect bounds;
    if (!display || !SDL_GetDisplayUsableBounds(display, &bounds)) {
        LOGE("Could not get the usable bounds of the display %u: %s",
             (unsigned) display, SDL_GetError());
        hide_window(panel);

        return;
    }

    struct sc_panel_placement_params params;
    if (!SDL_GetWindowPosition(panel->parent, &params.parent_x,
                               &params.parent_y)
            || !SDL_GetWindowSize(panel->parent, &params.parent_w,
                                  &params.parent_h)
            || !SDL_GetWindowSize(panel->window, &params.panel_w,
                                  &params.panel_h)) {
        LOGE("Could not get the video window geometry: %s", SDL_GetError());
        hide_window(panel);

        return;
    }
    params.gap = (int32_t) ceilf(SC_PANEL_DP_WINDOW_GAP * scale
                                 / panel->density);
    params.bounds_x = bounds.x;
    params.bounds_y = bounds.y;
    params.bounds_w = bounds.w;
    params.bounds_h = bounds.h;

    struct sc_panel_placement place = sc_panel_place(&params);
    LOGV("Panel placement: parent=%d,%d %dx%d panel=%dx%d bounds=%d,%d %dx%d "
         "visible=%d right=%d offset=%d,%d",
         params.parent_x, params.parent_y, params.parent_w, params.parent_h,
         params.panel_w, params.panel_h, params.bounds_x, params.bounds_y,
         params.bounds_w, params.bounds_h, place.visible, place.right,
         place.offset_x, place.offset_y);
    if (!place.visible) {
        hide_window(panel);

        return;
    }

    bool side_changed = panel->right != place.right;
    if (side_changed) {
        panel->right = place.right;
        ++panel->model.revision;
    }

    if (panel->offset_x != place.offset_x || panel->offset_y != place.offset_y
            || !panel->shown) {
        if (!SDL_SetWindowPosition(panel->window, place.offset_x,
                                   place.offset_y)) {
            LOGE("Could not move the panel to %d,%d: %s", place.offset_x,
                 place.offset_y, SDL_GetError());
        }
        panel->offset_x = place.offset_x;
        panel->offset_y = place.offset_y;
    }

    if (!panel->shown) {
        if (!SDL_ShowWindow(panel->window)) {
            LOGE("Could not show the panel: %s", SDL_GetError());

            return;
        }
        panel->shown = true;
        sc_panel_model_set_visible(&panel->model, true);
        LOGD("Panel shown on the %s", panel->right ? "right" : "left");
        render(panel);
    } else {
        render_if_changed(panel);
    }
}

static bool SDLCALL
parent_watcher(void *userdata, SDL_Event *event) {
    struct sc_panel *panel = userdata;

    switch (event->type) {
        case SDL_EVENT_WINDOW_SHOWN:
        case SDL_EVENT_WINDOW_HIDDEN:
        case SDL_EVENT_WINDOW_MOVED:
        case SDL_EVENT_WINDOW_RESIZED:
        case SDL_EVENT_WINDOW_MINIMIZED:
        case SDL_EVENT_WINDOW_MAXIMIZED:
        case SDL_EVENT_WINDOW_RESTORED:
        case SDL_EVENT_WINDOW_ENTER_FULLSCREEN:
        case SDL_EVENT_WINDOW_LEAVE_FULLSCREEN:
        case SDL_EVENT_WINDOW_DISPLAY_CHANGED:
        case SDL_EVENT_WINDOW_DISPLAY_SCALE_CHANGED:
            break;
        default:
            return true;
    }

    if (event->window.windowID != SDL_GetWindowID(panel->parent)) {
        return true;
    }

    sc_panel_update(panel);

    return true;
}

bool
sc_panel_init(struct sc_panel *panel, SDL_Window *parent,
              struct sc_panel_caps caps, bool screen_off,
              const struct sc_panel_callbacks *cbs, void *cbs_userdata) {
    assert(cbs && cbs->on_action);

    panel->parent = parent;
    panel->cbs = *cbs;
    panel->cbs_userdata = cbs_userdata;
    panel->tooltip_button = SC_PANEL_NO_BUTTON;
    panel->tooltip_timer = 0;
    panel->tooltip_generation = 0;
    panel->shown = false;
    panel->disabled = false;
    panel->right = true;
    panel->offset_x = 0;
    panel->offset_y = 0;
    panel->drawn_revision = 0;
    for (unsigned i = 0; i < SC_PANEL_ICON_COUNT; ++i) {
        panel->icons[i] = NULL;
    }
    panel->button_bg = NULL;

    float scale = SDL_GetWindowDisplayScale(parent);
    float density = SDL_GetWindowPixelDensity(parent);
    if (scale <= 0 || density <= 0) {
        LOGE("Could not get the display scale (%.2f) or the pixel density "
             "(%.2f) of the video window: %s", scale, density, SDL_GetError());

        return false;
    }
    panel->scale = scale;
    panel->density = density;

    sc_panel_model_init(&panel->model, caps, scale);
    sc_panel_model_set_screen_off(&panel->model, screen_off);
    sc_panel_model_set_visible(&panel->model, false);

    int w = (int) ceilf(panel->model.layout.width / density);
    int h = (int) ceilf(panel->model.layout.height / density);

    SDL_PropertiesID props = SDL_CreateProperties();
    if (!props) {
        LOGE("Could not create the panel window properties: %s",
             SDL_GetError());

        return false;
    }
    bool ok = SDL_SetPointerProperty(props, SDL_PROP_WINDOW_CREATE_PARENT_POINTER,
                                     parent);
    ok &= SDL_SetBooleanProperty(props, SDL_PROP_WINDOW_CREATE_MENU_BOOLEAN,
                                 true);
    ok &= SDL_SetBooleanProperty(props,
                                 SDL_PROP_WINDOW_CREATE_CONSTRAIN_POPUP_BOOLEAN,
                                 false);
    ok &= SDL_SetBooleanProperty(props, SDL_PROP_WINDOW_CREATE_FOCUSABLE_BOOLEAN,
                                 false);
    ok &= SDL_SetBooleanProperty(props, SDL_PROP_WINDOW_CREATE_HIDDEN_BOOLEAN,
                                 true);
    ok &= SDL_SetBooleanProperty(props,
                                 SDL_PROP_WINDOW_CREATE_HIGH_PIXEL_DENSITY_BOOLEAN,
                                 true);
    ok &= SDL_SetStringProperty(props, SDL_PROP_WINDOW_CREATE_TITLE_STRING,
                                "scrcpy panel");
    ok &= SDL_SetNumberProperty(props, SDL_PROP_WINDOW_CREATE_X_NUMBER, 0);
    ok &= SDL_SetNumberProperty(props, SDL_PROP_WINDOW_CREATE_Y_NUMBER, 0);
    ok &= SDL_SetNumberProperty(props, SDL_PROP_WINDOW_CREATE_WIDTH_NUMBER, w);
    ok &= SDL_SetNumberProperty(props, SDL_PROP_WINDOW_CREATE_HEIGHT_NUMBER, h);
    if (!ok) {
        LOGE("Could not set the panel window properties: %s", SDL_GetError());
        SDL_DestroyProperties(props);

        return false;
    }

    panel->window = SDL_CreateWindowWithProperties(props);
    SDL_DestroyProperties(props);
    if (!panel->window) {
        LOGE("Could not create the panel window %dx%d: %s", w, h,
             SDL_GetError());

        return false;
    }

    panel->renderer = SDL_CreateRenderer(panel->window, SDL_SOFTWARE_RENDERER);
    if (!panel->renderer) {
        LOGE("Could not create the panel renderer: %s", SDL_GetError());
        goto error_destroy_window;
    }

    if (!sc_panel_tooltip_init(&panel->tooltip, panel->window)) {
        goto error_destroy_renderer;
    }

    if (!create_textures(panel)) {
        goto error_destroy_tooltip;
    }

    if (!SDL_AddEventWatch(parent_watcher, panel)) {
        LOGE("Could not add the panel event watcher: %s", SDL_GetError());
        goto error_destroy_textures;
    }

    LOGD("Panel created: window=%dx%d pixels=%dx%d scale=%.2f density=%.2f",
         w, h, panel->model.layout.width, panel->model.layout.height, scale,
         density);

    sc_panel_update(panel);
    return true;

error_destroy_textures:
    destroy_textures(panel);
error_destroy_tooltip:
    sc_panel_tooltip_destroy(&panel->tooltip);
error_destroy_renderer:
    SDL_DestroyRenderer(panel->renderer);
error_destroy_window:
    SDL_DestroyWindow(panel->window);

    return false;
}

void
sc_panel_destroy(struct sc_panel *panel) {
    SDL_RemoveEventWatch(parent_watcher, panel);
    hide_window(panel);
    destroy_textures(panel);
    sc_panel_tooltip_destroy(&panel->tooltip);
    SDL_DestroyRenderer(panel->renderer);
    SDL_DestroyWindow(panel->window);
}

void
sc_panel_set_paused(struct sc_panel *panel, bool paused) {
    sc_panel_model_set_paused(&panel->model, paused);
}

void
sc_panel_set_screen_off(struct sc_panel *panel, bool screen_off) {
    sc_panel_model_set_screen_off(&panel->model, screen_off);
    render_if_changed(panel);
}

void
sc_panel_disable(struct sc_panel *panel) {
    panel->disabled = true;
    hide_window(panel);
}

static inline int32_t
to_window_px(const struct sc_panel *panel, float coord) {
    return (int32_t) floorf(coord * panel->density);
}

bool
sc_panel_handle_event(struct sc_panel *panel, const SDL_Event *event) {
    if (SDL_GetWindowFromEvent(event) != panel->window) {
        return false;
    }

    struct sc_panel_action action;
    struct sc_panel_model *m = &panel->model;

    switch (event->type) {
        case SDL_EVENT_MOUSE_MOTION: {
            int before = m->hover;
            sc_panel_model_mouse_move(m, to_window_px(panel, event->motion.x),
                                      to_window_px(panel, event->motion.y));
            if (before != m->hover) {
                start_tooltip_timer(panel,
                                    m->pressed == SC_PANEL_NO_BUTTON
                                        ? m->hover : SC_PANEL_NO_BUTTON);
            }
            break;
        }
        case SDL_EVENT_WINDOW_MOUSE_LEAVE:
            sc_panel_model_mouse_leave(m);
            cancel_tooltip(panel);
            break;
        case SDL_EVENT_MOUSE_BUTTON_DOWN:
            if (event->button.button != SDL_BUTTON_LEFT) {
                break;
            }
            cancel_tooltip(panel);
            if (sc_panel_model_mouse_down(
                    m, to_window_px(panel, event->button.x),
                    to_window_px(panel, event->button.y), &action)) {
                dispatch(panel, &action);
            }
            break;
        case SDL_EVENT_MOUSE_BUTTON_UP:
            if (event->button.button != SDL_BUTTON_LEFT) {
                break;
            }
            if (sc_panel_model_mouse_up(
                    m, to_window_px(panel, event->button.x),
                    to_window_px(panel, event->button.y), &action)) {
                dispatch(panel, &action);
            }
            break;
        case SDL_EVENT_WINDOW_EXPOSED:
            if (panel->shown) {
                render(panel);
            }
            break;
        default:
            break;
    }

    render_if_changed(panel);

    return true;
}
