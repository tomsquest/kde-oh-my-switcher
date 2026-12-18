/*
 Holds Ctrl+Tab in a KWin, so that the switcher stays open for a screenshot.
   fakekey <hold_ms>
 Uses KWin's fake input protocol: dev/screenshot.sh allows it in its own KWin.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <wayland-client.h>
#include "fake-input.h"

#define KEY_LEFTCTRL 29
#define KEY_TAB 15

static struct org_kde_kwin_fake_input *fake_input;

static void global(void *data, struct wl_registry *registry, uint32_t name,
                   const char *interface, uint32_t version)
{
    if (!strcmp(interface, org_kde_kwin_fake_input_interface.name))
        fake_input = wl_registry_bind(registry, name, &org_kde_kwin_fake_input_interface,
                                      version < 4 ? version : 4);
}

static void global_remove(void *data, struct wl_registry *registry, uint32_t name) {}

static const struct wl_registry_listener listener = {global, global_remove};

static void key(struct wl_display *display, int code, int pressed)
{
    org_kde_kwin_fake_input_keyboard_key(fake_input, code, pressed);
    wl_display_roundtrip(display);
    usleep(50000);
}

int main(int argc, char **argv)
{
    int hold_ms = argc > 1 ? atoi(argv[1]) : 3000;
    struct wl_display *display = wl_display_connect(NULL);
    if (!display) {
        fprintf(stderr, "fakekey: no Wayland display\n");
        return 1;
    }
    wl_registry_add_listener(wl_display_get_registry(display), &listener, NULL);
    wl_display_roundtrip(display);
    if (!fake_input) {
        fprintf(stderr, "fakekey: the compositor has no fake input\n");
        return 1;
    }
    org_kde_kwin_fake_input_authenticate(fake_input, "fakekey", "screenshot");
    key(display, KEY_LEFTCTRL, 1);
    key(display, KEY_TAB, 1);
    key(display, KEY_TAB, 0);
    usleep(hold_ms * 1000);
    key(display, KEY_LEFTCTRL, 0);
    wl_display_disconnect(display);
    return 0;
}
