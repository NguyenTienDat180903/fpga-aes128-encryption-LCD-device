#include <Arduino.h>
#include <SPI.h>
#include <SD.h>
#include <HardwareSerial.h>
#include "stdio.h" 
#include <sd_manager.h>
#include <process.h>
// BỔ SUNG: Thêm file header Web Server
#include "upload_file.h" 

#define RX_PIN 16
#define TX_PIN 17
#define UART_BAUD_RATE 115200

HardwareSerial MySerial(1);

void setup() {
    Serial.begin(115200);
    
    Serial2.setRxBufferSize(256); 
    Serial2.begin(UART_BAUD_RATE, SERIAL_8N1, RX_PIN, TX_PIN);

    MySerial.begin(115200, SERIAL_8N1, 5, 18);
    
    sd_init();
    
    // BỔ SUNG: Khởi tạo Web Server (bao gồm cả kết nối WiFi)
    setupWebserver(); 
    
    display_menu();
}

void loop() {
    // Không cần gọi hàm xử lý client của Web Server (nhờ AsyncWebServer)
    
    if (MySerial.available()) {
        char c = MySerial.read();
        Serial.printf("\nĐã nhận lệnh từ ESP32-S3: %c\n", c);
        
        if (c =='1') 
        {
            Serial.printf("\n\n======== BẮT ĐẦU MÃ HOÁ FILE TEXT1 ========\n");
            encrypt_cycle(0);
        }
        else if (c == '2')
        {
            Serial.printf("\n\n======== BẮT ĐẦU GIẢI MÃ FILE TEXT1 ========\n");
            decrypt_cycle(0);
        }
        else if (c =='3') 
        {
            Serial.printf("\n\n======== BẮT ĐẦU MÃ HOÁ FILE PDF ========\n");
            encrypt_cycle(3);
        }
        else if (c == '4')
        {
            Serial.printf("\n\n======== BẮT ĐẦU GIẢI MÃ FILE PDF ========\n");
            decrypt_cycle(3);
        }
        else if (c =='5') 
        {
            Serial.printf("\n\n======== BẮT ĐẦU MÃ HOÁ FILE PNG ========\n");
            encrypt_cycle(2);
        }
        else if (c == '6')
        {
            Serial.printf("\n\n======== BẮT ĐẦU GIẢI MÃ FILE PNG ========\n");
            decrypt_cycle(2);
        }
        else if (c =='7') 
        {
            Serial.printf("\n\n======== BẮT ĐẦU MÃ HOÁ FILE TEXT2 ========\n");
            encrypt_cycle(1);
        }
        else if (c == '8')
        {
            Serial.printf("\n\n======== BẮT ĐẦU GIẢI MÃ FILE TEXT2 ========\n");
            decrypt_cycle(1);
        }
        
        DONE_check();
    }
}