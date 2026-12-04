#include "sd_manager.h"

SPIClass SPI_HSPI(HSPI);

void sd_init(void)
{
    Serial.println("Khởi tạo SPI HSPI...");
    delay(100);
    SPI_HSPI.begin(SD_SCK, SD_MISO, SD_MOSI, SD_CS);
    Serial.println("Khởi tạo SD card...");
    if (!SD.begin(SD_CS, SPI_HSPI)) { 
        Serial.println(" SD init failed!");
        return;
    }
    Serial.println(" SD card OK");
}

bool ensureSDCardReady() {
    if (SD.cardType() == CARD_NONE || SD.totalBytes() == 0) {
        Serial.println("\n  Phát hiện thẻ SD bị ngắt kết nối. Đang thử khởi tạo lại...");
        
        SD.end(); 
        delay(100); 

        if (!SD.begin(SD_CS, SPI_HSPI)) { 
            Serial.println(" LỖI: Không thể kết nối lại thẻ SD! Vui lòng kiểm tra khe cắm.");
            return false;
        }
        Serial.println("Đã kết nối lại thẻ SD thành công.");
    }
    return true;
}

void writeFile(const char *filename, const String & data) {
    File file = SD.open(filename, FILE_WRITE); 
    if (!file) {
        Serial.printf(" Không thể mở file %s để ghi!\n", filename);
        return;
    }
    file.print(data); 
    file.close();
}

void readFile(const char *filename) {
    if (!ensureSDCardReady()) return;

    File file = SD.open(filename);
    if (file) {
        Serial.println("Nội dung của file:");
        while (file.available()) {
            Serial.write(file.read());
        }
        file.close();
        Serial.println("\nĐọc file hoàn tất.");
    } else {
        Serial.printf("xxxLỖI: Không thể mở file %s để đọc.\n", filename);
    }
}

void delete_file_by_name(const char* filename) {
    if (!ensureSDCardReady()) return;
    
    if (SD.exists(filename)) {
        if (SD.remove(filename)) {
            Serial.printf("DEBUG: Đã xóa file thành công: %s\n", filename); 
        } else {
            Serial.printf("DEBUG: LỖI xóa file: %s\n", filename); 
        }
    } else {
        Serial.printf("DEBUG: File không tồn tại để xóa: %s\n", filename);
    }
}