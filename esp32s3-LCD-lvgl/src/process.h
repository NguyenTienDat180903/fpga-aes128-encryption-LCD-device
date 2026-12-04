#ifndef PROCESS_H
#define PROCESS_H

#include <ui.h>
#include <Arduino.h>
#include <HardwareSerial.h>
#include <lvgl.h>
 // 1. ma hoa text 1
 // 2. giai ma text 1
 // 3. ma hoa text 2
 // 4. giai ma text 2
 // 5. ma hoa pdf
 // 6. giai ma pdf
 // 7. ma hoa png
 // 8. giai ma png
 // 9 = A
 // UART1
 extern HardwareSerial MySerial; 
extern bool txt_1, txt_2, pdf, png;

void ui_event_Image9_check(lv_event_t * e);
void ui_event_Image3_check(lv_event_t * e);
void ui_event_Image4_check(lv_event_t * e);
void ui_event_Image8_check(lv_event_t * e);
void ui_event_Image14_check();
void ui_intit_check(void);
void ui_Show_screen_1(void);

#endif
