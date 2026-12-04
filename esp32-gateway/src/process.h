#ifndef PROCESS_H
#define PROCESS_H

#include <Arduino.h>
#include <SD.h>
#include <SPI.h>
#include <sd_manager.h>

#define BLOCK_SIZE 16
// THÊM: Kích thước bộ đệm lớn hơn cho SD Card (16 * 64 khối)
#define SD_BUFFER_SIZE 4096
#define RX_PIN 16
#define TX_PIN 17
#define UART_BAUD_RATE 115200
#define SD_CS_PIN 5
#define INTER_BYTE_DELAY 0 
#define INTER_BLOCK_DELAY_US 0

extern const byte MODE_ENCRYPT;
extern const byte MODE_DECRYPT;
extern HardwareSerial MySerial;
extern const char* INPUT_FILES[4];
extern const char* ENCRYPTED_FILES[4];
extern const char* TEMP_DECRYPT_FILES[4];
extern const char* FINAL_OUTPUT_FILES[4];
extern const byte AES_KEY[BLOCK_SIZE];
extern bool DONE;

bool sendAndReceiveFPGA_Polling(const byte* dataOut, byte* dataIn, const byte mode); 
bool processFileWithFPGA(const char *inputFile, const char *outputFile, const byte mode); 
void removePKCS7Padding(const char* inputFile, const char* outputFile);
void run_software_wakeup();
void display_menu();
bool encrypt_cycle(int index) ;
bool decrypt_cycle(int index);
void listAllFiles(const char * dirname, uint8_t levels);
void DONE_check(void);

#endif