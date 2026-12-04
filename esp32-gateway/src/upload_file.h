#ifndef UPLOAD_FILE_H
#define UPLOAD_FILE_H

#include <Arduino.h>
#include <WiFi.h>
#include <ESPAsyncWebServer.h>
#include <SD.h>
#include <SPI.h>

// Thay đổi thông tin Wifi của bạn ở đây
#define WIFI_SSID ""
#define WIFI_PASSWORD ""

// Khai báo hàm khởi tạo Web Server
void setupWebserver();

// Hàm xử lý loop (để trống khi dùng AsyncWebServer)
void handleWebserverClient(); 

#endif