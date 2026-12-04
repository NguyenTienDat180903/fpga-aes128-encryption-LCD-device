#include "process.h"

// <<< ĐÃ SỬA: Thêm cờ ERROR
bool DONE = false;
bool ERROR = false;
const byte MODE_ENCRYPT = 0x00;
const byte MODE_DECRYPT = 0x01;

const char* INPUT_FILES[4] = {
    "/test1.dat",
    "/test2.dat",
    "/PNG.dat",
    "/PDF.dat"
};

const char* ENCRYPTED_FILES[4] = {
    "/ciphertext1.bin",
    "/ciphertext2.bin",
    "/ciphertext3.bin",
    "/ciphertext4.bin"
};

const char* TEMP_DECRYPT_FILES[4] = {
    "/temp_decrypt1.bin",
    "/temp_decrypt2.bin",
    "/temp_decrypt3.bin",
    "/temp_decrypt4.bin"
};

const char* FINAL_OUTPUT_FILES[4] = {
    "/output1.dat",
    "/output2.dat",
    "/output3.dat",
    "/output4.dat"
};

const byte AES_KEY[BLOCK_SIZE] = {
    0x2B, 0x7E, 0x15, 0x16,
    0x28, 0xAE, 0xD2, 0xAF,
    0xAB, 0xF7, 0x15, 0x88,
    0x09, 0xCF, 0x4F, 0x3C
};

bool sendAndReceiveFPGA_Polling(const byte* dataOut, byte* dataIn, const byte mode) {
    while (Serial2.available()) { Serial2.read(); }

    Serial2.write(mode);
    delay(INTER_BYTE_DELAY); 

    for (int i = 0; i < BLOCK_SIZE; i++) {
        Serial2.write(dataOut[i]);
        delay(INTER_BYTE_DELAY); 
    }

    for (int i = 0; i < BLOCK_SIZE; i++) {
        Serial2.write(AES_KEY[i]);
        delay(INTER_BYTE_DELAY); 
    }
    
    Serial2.flush(); 

    int received = 0;
    unsigned long startTime = millis();
    // ĐỀ XUẤT 3: Giảm timeout từ 500ms xuống 100ms
    const unsigned long timeout = 50; 
    while (received < BLOCK_SIZE) {
        if (Serial2.available()) {
            dataIn[received++] = Serial2.read();
            startTime = millis(); 
        }
        if (millis() - startTime > timeout) { 
            Serial.println("\nxxxLỖI: Timeout! FPGA không phản hồi.");
            return false;
        }
    }
    return true;
}

bool processFileWithFPGA(const char *inputFile, const char *outputFile, const byte mode) {
    if (!ensureSDCardReady()) return false;

    File fin = SD.open(inputFile, FILE_READ);
    if (!fin) {
        Serial.printf("xxxLỖI: Không mở được file đầu vào: %s\n", inputFile);
        return false;
    }
    
    if (SD.exists(outputFile)) { SD.remove(outputFile); }
    File fout = SD.open(outputFile, FILE_WRITE);
    if (!fout) {
        Serial.printf("xxxLỖI: Không mở được file đầu ra: %s\n", outputFile);
        fin.close();
        return false;
    }
    
    // ĐỀ XUẤT 4: Sử dụng bộ đệm lớn để tối ưu hóa thao tác SD Card
    byte sd_buffer[SD_BUFFER_SIZE]; 
    byte ack[BLOCK_SIZE]; 
    bool operationSuccess = true;

    if (mode == MODE_DECRYPT) {
        // GIẢI MÃ: Đảm bảo đọc bội số của BLOCK_SIZE
        while (fin.available()) {
            // Đọc một khối lớn (ví dụ: 1024 bytes)
            int bytesRead = fin.read(sd_buffer, SD_BUFFER_SIZE);
            if (bytesRead <= 0) break;
            
            // Số lượng khối 16-byte để xử lý trong đệm
            int numBlocks = bytesRead / BLOCK_SIZE;
            
            if (bytesRead % BLOCK_SIZE != 0) {
                Serial.println("xxxLỖI: File mã hóa bị hỏng, không đúng bội số 16.");
                operationSuccess = false;
                break;
            }

            for (int i = 0; i < numBlocks; i++) {
                byte* input_block = &sd_buffer[i * BLOCK_SIZE];
                
                bool success = sendAndReceiveFPGA_Polling(input_block, ack, mode); 
                if (success) { 
                    fout.write(ack, BLOCK_SIZE); 
                } else { 
                    Serial.println("xxxTIMEOUT/LỖI GIAO TIẾP -> Hủy bỏ quá trình."); 
                    operationSuccess = false;
                    break; 
                }
                delayMicroseconds(INTER_BLOCK_DELAY_US);
            }

            if (!operationSuccess) break;
        }
    } else {
        // MÃ HÓA: Đọc khối lớn, xử lý 16 byte, và xử lý khối cuối (padding)
        unsigned long fileSize = fin.size();
        unsigned long processed = 0;

        // Xử lý các khối không phải cuối cùng (đủ 1024 bytes)
        while (processed + SD_BUFFER_SIZE <= fileSize) {
            fin.read(sd_buffer, SD_BUFFER_SIZE);
            
            // Lặp qua 64 khối trong bộ đệm 1024 bytes
            for (int i = 0; i < SD_BUFFER_SIZE / BLOCK_SIZE; i++) {
                byte* input_block = &sd_buffer[i * BLOCK_SIZE];

                bool success = sendAndReceiveFPGA_Polling(input_block, ack, mode); 
                if (success) { 
                    fout.write(ack, BLOCK_SIZE); 
                } else { 
                    Serial.println("xxxTIMEOUT/LỖI GIAO TIẾP -> Hủy bỏ quá trình."); 
                    operationSuccess = false;
                    break; 
                }
                delayMicroseconds(INTER_BLOCK_DELAY_US);
            }
            processed += SD_BUFFER_SIZE;
            if (!operationSuccess) break;
        }

        // Xử lý các khối còn lại (nhỏ hơn 1024 bytes) và khối cuối cùng (padding)
        if (operationSuccess) {
            int remainingBytes = fileSize - processed;
            
            // Xử lý các khối nguyên vẹn còn lại
            while (remainingBytes >= BLOCK_SIZE) {
                fin.read(sd_buffer, BLOCK_SIZE); // Đọc 16 bytes trực tiếp
                
                bool success = sendAndReceiveFPGA_Polling(sd_buffer, ack, mode); 
                if (success) { 
                    fout.write(ack, BLOCK_SIZE); 
                } else { 
                    Serial.println("xxxTIMEOUT/LỖI GIAO TIẾP -> Hủy bỏ quá trình."); 
                    operationSuccess = false;
                    break; 
                }
                remainingBytes -= BLOCK_SIZE;
                processed += BLOCK_SIZE;
                delayMicroseconds(INTER_BLOCK_DELAY_US);
            }
        }
        
        // Xử lý padding (khối cuối cùng)
        if (operationSuccess) {
            int lastBytesRead = fin.read(sd_buffer, BLOCK_SIZE);
            if (lastBytesRead == -1) lastBytesRead = 0; // Đảm bảo là 0 nếu hết file
            
            byte padding_length = BLOCK_SIZE - lastBytesRead;
            for(int i = lastBytesRead; i < BLOCK_SIZE; i++) {
                sd_buffer[i] = padding_length;
            }
            
            bool success = sendAndReceiveFPGA_Polling(sd_buffer, ack, mode); 
            if (success) { 
                fout.write(ack, BLOCK_SIZE); 
            } else { 
                Serial.println("xxxTIMEOUT KHI XỬ LÝ KHỐI CUỐI -> Hủy bỏ."); 
                operationSuccess = false;
            }
        }
    }
    
    fin.close();
    fout.close();

    if (!operationSuccess) {
        Serial.printf("Đã xảy ra lỗi! Đang xóa file đầu ra bị lỗi (%s) để tránh hỏng dữ liệu.\n", outputFile);
        if (ensureSDCardReady()) SD.remove(outputFile); 
        return false; 
    }

    return true; 
}

// ... các hàm khác không thay đổi ...

void removePKCS7Padding(const char* inputFile, const char* outputFile) {
    if (!ensureSDCardReady()) return;

    File fin = SD.open(inputFile, FILE_READ);
    if (!fin) {
        Serial.printf("xxxLỖI: Không thể mở file trung gian: %s\n", inputFile);
        return;
    }

    unsigned long fileSize = fin.size();
    if (fileSize == 0 || fileSize % BLOCK_SIZE != 0) {
        Serial.println("xxxLỖI: File giải mã trung gian bị hỏng (sai kích thước).");
        fin.close();
        return;
    }

    if (SD.exists(outputFile)) { SD.remove(outputFile); }
    File fout = SD.open(outputFile, FILE_WRITE);
    if (!fout) {
        Serial.printf("xxxLỖI: Không thể mở file đầu ra: %s\n", outputFile);
        fin.close();
        return;
    }

    fin.seek(fileSize - 1);
    byte padding_length = fin.read();

    if (padding_length == 0 || padding_length > BLOCK_SIZE) {
        Serial.println("xxxLỖI: Padding không hợp lệ. Giữ nguyên file mã hóa.");
        fin.close();
        fout.close();
        SD.remove(outputFile); 
        return;
    }

    fin.seek(0);
    unsigned long validDataSize = fileSize - padding_length;
    // Tăng kích thước bộ đệm đọc lên SD_BUFFER_SIZE
    byte buffer[SD_BUFFER_SIZE]; 
    
    while (validDataSize > 0) {
        int bytesToRead = (validDataSize > sizeof(buffer)) ? sizeof(buffer) : validDataSize;
        int bytesRead = fin.read(buffer, bytesToRead);
        if (bytesRead <= 0) break;
        fout.write(buffer, bytesRead);
        validDataSize -= bytesRead;
    }

    fin.close();
    fout.close();
    Serial.println(" Đã lọc padding PKCS#7 và lưu file cuối cùng.");
}

void run_software_wakeup() {
    byte trash[BLOCK_SIZE] = {0}; 
    sendAndReceiveFPGA_Polling(trash, trash, MODE_ENCRYPT); 
}

void display_menu() {
    Serial.println("\n=============================================");
    Serial.println("       CHỌN CHẾ ĐỘ AES (115200 BAUD)         ");
    Serial.println("=============================================");
}

// <<< ĐÃ THÊM: Hàm thiết lập cờ ERROR
void ERROR_check(void)
{
    ERROR = true;
}

bool encrypt_cycle(int index) {
    if (index < 0 || index >= 4) {
        Serial.println("xxxLỖI: Chỉ số file không hợp lệ (phải từ 0-3).");
        ERROR_check(); // Báo lỗi
        return false;
    }
    if (!ensureSDCardReady()) {
        ERROR_check(); // Báo lỗi SD
        return false;
    }

    const char* inputFile = INPUT_FILES[index];
    const char* encryptedFile = ENCRYPTED_FILES[index];
    
    if (!SD.exists(inputFile)) {
        Serial.printf("\nxxxLỖI: Không tìm thấy file đầu vào (%s). Nếu đã mã hóa thành công trước đó, file này đã bị xóa.\n", inputFile);
        ERROR_check(); // Báo lỗi thiếu file
        return false;
    }
    
    run_software_wakeup(); 
    
    delete_file_by_name(encryptedFile);
    
    bool success = processFileWithFPGA(inputFile, encryptedFile, MODE_ENCRYPT);
    
    if (success) {
        DONE = true;
        delete_file_by_name(inputFile); 
        Serial.printf("MÃ HÓA THÀNH CÔNG! File gốc đã xóa. File mới: %s\n", encryptedFile);
        return true;
    } else {
        Serial.println("QUÁ TRÌNH THẤT BẠI HOẶC TIMEOUT.");
        Serial.printf("ĐÃ GIỮ NGUYÊN FILE GỐC (%s) ĐỂ BẠN THỬ LẠI.\n", inputFile);
        delete_file_by_name(encryptedFile); 
        ERROR_check(); // Báo lỗi Timeout/FPGA
        return false;
    }
}

bool decrypt_cycle(int index) {
    if (index < 0 || index >= 4) {
        Serial.println("xxxLỖI: Chỉ số file không hợp lệ (phải từ 0-3).");
        ERROR_check(); // Báo lỗi
        return false;
    }
    if (!ensureSDCardReady()) {
        ERROR_check(); // Báo lỗi SD
        return false;
    }

    const char* encryptedFile = ENCRYPTED_FILES[index];
    const char* tempDecryptFile = TEMP_DECRYPT_FILES[index];
    const char* finalOutputFile = FINAL_OUTPUT_FILES[index];
    
    if (!SD.exists(encryptedFile)) {
        Serial.printf("\nxxxLỖI: Không tìm thấy file mã hóa (%s). Nếu đã giải mã thành công trước đó, file này đã bị xóa.\n", encryptedFile);
        ERROR_check(); // Báo lỗi thiếu file
        return false;
    }
    
    run_software_wakeup(); 
    
    delete_file_by_name(tempDecryptFile); 
    
    bool success = processFileWithFPGA(encryptedFile, tempDecryptFile, MODE_DECRYPT);
    
    if (success) {
        DONE = true;
        removePKCS7Padding(tempDecryptFile, finalOutputFile); 
        
        delete_file_by_name(encryptedFile); 
        delete_file_by_name(tempDecryptFile); 
        
        Serial.printf("\nGIẢI MÃ THÀNH CÔNG! File kết quả: %s\n", finalOutputFile);
        return true;
    } else {
        Serial.println("QUÁ TRÌNH THẤT BẠI HOẶC TIMEOUT.");
        Serial.printf("ĐÃ GIỮ NGUYÊN FILE MÃ HÓA (%s) ĐỂ BẠN THỬ LẠI.\n", encryptedFile);
        delete_file_by_name(tempDecryptFile); 
        delete_file_by_name(finalOutputFile); 
        ERROR_check(); // Báo lỗi Timeout/FPGA
        return false;
    }
}

void listAllFiles(const char * dirname, uint8_t levels) {
    Serial.printf("\n Danh sách file trong thư mục: %s\n", dirname);

    File root = SD.open(dirname);
    if (!root) {
        Serial.println("Không mở được thư mục!");
        return;
    }
    if (!root.isDirectory()) {
        Serial.println("Đây không phải thư mục!");
        return;
    }

    File file = root.openNextFile();

    while (file) {
        Serial.print(file.isDirectory() ? "[DIR] " : "   ");
        Serial.print(file.name());

        if (!file.isDirectory()) {
            Serial.print("\t");
            Serial.print(file.size());
            Serial.println(" bytes");
        } else {
            Serial.println();

            if (levels) {
                listAllFiles(file.name(), levels - 1);
            }
        }

        file = root.openNextFile();
    }
}

void DONE_check(void)
{
    if(DONE)
    {
        MySerial.print("A"); // Gửi tín hiệu Thành công
        DONE = false;
        ERROR = false;
    } 
    else if (ERROR) 
    {
        MySerial.print("E"); // Gửi tín hiệu Lỗi
        ERROR = false;
    }
}