#include "process.h"

bool txt_1 = true;
bool txt_2 = true;
bool pdf   = true;
bool png   = true;
HardwareSerial MySerial(1); 

void ui_event_Image9_check(lv_event_t * e)
{
    lv_event_code_t event_code = lv_event_get_code(e);

    if(event_code == LV_EVENT_CLICKED) {
        if(txt_1 == true)
        {
         MySerial.println("1"); 
         txt_1 = false ; 
        }
        else{
           MySerial.println("2"); 
         txt_1 = true ; 
        }
    }
}

void ui_event_Image3_check(lv_event_t * e)
{
    lv_event_code_t event_code = lv_event_get_code(e);

    if(event_code == LV_EVENT_CLICKED) {
         if(pdf == true)
        {
         MySerial.println("3"); 
         pdf = false ; 
        }
        else{
           MySerial.println("4"); 
         pdf = true ; 
        }
    }
}

void ui_event_Image4_check(lv_event_t * e)
{
    lv_event_code_t event_code = lv_event_get_code(e);

    if(event_code == LV_EVENT_CLICKED) {
       if(png == true)
        {
         MySerial.println("5"); 
         png = false ; 
        }
        else{
           MySerial.println("6"); 
         png = true ; 
        }
    }
}

void ui_event_Image8_check(lv_event_t * e)
{
    lv_event_code_t event_code = lv_event_get_code(e);

    if(event_code == LV_EVENT_CLICKED) {
         if(txt_2 == true)
        {
         MySerial.println("7"); 
         txt_2 = false ; 
        }
        else{
           MySerial.println("8"); 
         txt_2 = true ; 
        }
    }
}


void ui_event_Image14_check(void)
{
     lv_obj_t *cur = lv_scr_act();
 if (MySerial.available()) {
    char c = MySerial.read();
    if (c == 'A'&& cur == ui_Screen2) {
        // Serial.println(c);
        // delay(1000);
        _ui_screen_change(&ui_Screen1, LV_SCR_LOAD_ANIM_FADE_ON, 0, 0, &ui_Screen1_screen_init);
    }
    c = '0';
}
}  

void ui_intit_check(void)
{
    lv_obj_add_event_cb(ui_Image9, ui_event_Image9_check, LV_EVENT_ALL, NULL);
    lv_obj_add_event_cb(ui_Image3, ui_event_Image3_check, LV_EVENT_ALL, NULL);
    lv_obj_add_event_cb(ui_Image4, ui_event_Image4_check, LV_EVENT_ALL, NULL);
    lv_obj_add_event_cb(ui_Image8, ui_event_Image8_check, LV_EVENT_ALL, NULL);
}
void ui_Show_screen_1(void)
{
    // txt_2
    if(png == true)
    {
    lv_obj_add_flag(ui_Image13, LV_OBJ_FLAG_HIDDEN);
    }
    else 
    {
          lv_obj_clear_flag(ui_Image13, LV_OBJ_FLAG_HIDDEN);
    }
    //png
     if(pdf == true)
    {
    lv_obj_add_flag(ui_Image12 , LV_OBJ_FLAG_HIDDEN);
    }
    else 
    {
          lv_obj_clear_flag(ui_Image12 , LV_OBJ_FLAG_HIDDEN);
    }
    // txt1
     if(txt_2 == true)
    {
    lv_obj_add_flag(ui_Image10 , LV_OBJ_FLAG_HIDDEN);
    }
    else 
    {
          lv_obj_clear_flag(ui_Image10 , LV_OBJ_FLAG_HIDDEN);
    }
    // 
     if(txt_1 == true )
    {
    lv_obj_add_flag(ui_Image11 , LV_OBJ_FLAG_HIDDEN);
    }
    else 
    {
          lv_obj_clear_flag(ui_Image11 , LV_OBJ_FLAG_HIDDEN);
    }
}