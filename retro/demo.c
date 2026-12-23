// Original controller and video diagnostic. Public domain.
#include <libdragon.h>
int main(void) {
    display_init(RESOLUTION_320x240, DEPTH_16_BPP, 2, GAMMA_NONE, FILTERS_RESAMPLE);
    rdpq_init();
    joypad_init();
    rdpq_text_register_font(1, rdpq_font_load_builtin(FONT_BUILTIN_DEBUG_VAR));
    int x = 160, direction = 1;
    while (1) {
        joypad_poll();
        joypad_buttons_t b = joypad_get_buttons_held(JOYPAD_PORT_1);
        x += b.d_left ? -2 : (b.d_right ? 2 : direction);
        if (x >= 288) { x = 288; direction = -1; }
        if (x <= 32) { x = 32; direction = 1; }
        surface_t *frame = display_get();
        rdpq_attach(frame, NULL);
        rdpq_clear(b.a ? (color_t){12,121,110,255} : (color_t){14,48,158,255});
        rdpq_text_print(NULL, 1, 80, 84, "NOEL RETRO STUDIO");
        rdpq_text_print(NULL, 1, 76, 114, "N64   /   VIDEO + INPUT");
        rdpq_text_print(NULL, 1, x-5, 152, "<>");
        rdpq_text_print(NULL, 1, 68, 190, "A  /  CAMBIAR EL COLOR");
        rdpq_detach_show();
    }
}
