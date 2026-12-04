#ifndef SD_MANAGER_H
#define SD_MANAGER_H

#include <Arduino.h>
#include <SD.h>
#include <SPI.h>

#define SD_CS 25
#define SD_SCK 14
#define SD_MISO 27
#define SD_MOSI 26

extern SPIClass SPI_HSPI;

void sd_init(void);
void readFile(const char *filename);
void writeFile(const char *filename, const String & data);
bool ensureSDCardReady();
void delete_file_by_name(const char* filename);

#endif