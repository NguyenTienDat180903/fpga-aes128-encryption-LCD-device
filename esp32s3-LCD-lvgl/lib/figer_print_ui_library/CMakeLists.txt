SET(SOURCES screens/ui_Screen3.c
    screens/ui_Screen1.c
    screens/ui_Screen2.c
    ui.c
    components/ui_comp_hook.c
    ui_helpers.c
    images/ui_img_fingerprint_png.c
    images/ui_img_1123694056.c
    images/ui_img_233235268.c
    images/ui_img_123641880.c
    images/ui_img_padlock_png.c
    images/ui_img_1903158675.c)

add_library(ui ${SOURCES})
