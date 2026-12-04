#include "upload_file.h"

// Khai báo Web Server và biến File toàn cục
AsyncWebServer server(80);
File uploadFile; 

// Hàm định dạng dung lượng file
String humanReadableSize(const size_t bytes) {
    if (bytes < 1024) return String(bytes) + " B";
    else if (bytes < (1024 * 1024)) return String(bytes / 1024.0) + " KB";
    else if (bytes < (1024 * 1024 * 1024)) return String(bytes / 1024.0 / 1024.0) + " MB";
    else return String(bytes / 1024.0 / 1024.0 / 1024.0) + " GB";
}

// Tạo HTML danh sách file (Đã thêm logic bỏ qua file hệ thống)
String listFiles(bool ishtml = false) {
    String returnText = "";
    File root = SD.open("/");
    File foundfile = root.openNextFile();

    if (ishtml) {
        returnText += "<table class='file-table'><tr><th>Name</th><th>Size</th><th>Action</th></tr>";
    }

    while (foundfile) {
        String filename = String(foundfile.name());
        
        // BỎ QUA: Thư mục hệ thống Windows và các file/thư mục ẩn (bắt đầu bằng .)
        if (filename.equalsIgnoreCase("System Volume Information") || 
            filename.equalsIgnoreCase("RECYCLER") || 
            filename.startsWith(".")) 
        {
            foundfile = root.openNextFile();
            continue; 
        }

        if (ishtml) {
            if (!filename.startsWith("/")) filename = "/" + filename;
            
            returnText += "<tr><td>" + filename + "</td><td>" + humanReadableSize(foundfile.size()) + "</td>";
            
            // Nút Download/Delete
            returnText += "<td class='actions'>";
            returnText += "<a href='" + filename + "' download><button class='btn-download'>Download</button></a>";
            // Sử dụng JavaScript để xác nhận trước khi xóa
            returnText += " <button class='btn-delete' onclick=\"if(confirm('Chắc chắn xóa file " + filename + "?')) { window.location.href='/delete?file=" + filename + "'; }\">Delete</button>";
            returnText += "</td></tr>";
        }
        foundfile = root.openNextFile();
    }

    if (ishtml) {
        returnText += "</table>";
    }
    root.close();
    return returnText;
}

// HTML trang chủ (ĐÃ SỬA: Tự động gửi form khi chọn file)
String indexHTML() {
    String html = "<!DOCTYPE html><html><head><title>ESP32 File Manager</title>";
    html += "<meta name='viewport' content='width=device-width, initial-scale=1'>";
    
    // TỰ ĐỘNG REFRESH: Trang sẽ tự động load lại mỗi 5 giây để cập nhật trạng thái
    html += "<meta http-equiv='refresh' content='5'>"; 
    
    // CSS Giao diện đẹp hơn
    html += "<style>";
    html += "body { font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; margin: 20px; background-color: #f4f7f6; color: #333; }";
    html += "h2 { color: #007bff; border-bottom: 2px solid #007bff; padding-bottom: 10px; }";
    html += "h3 { color: #555; }";
    html += "hr { border: 0; height: 1px; background-color: #ddd; margin: 20px 0; }";
    html += ".file-table { width: 100%; border-collapse: collapse; margin-top: 15px; box-shadow: 0 2px 5px rgba(0,0,0,0.1); background-color: #fff; }";
    html += ".file-table th, .file-table td { border: 1px solid #e0e0e0; padding: 12px 15px; text-align: left; }";
    html += ".file-table th { background-color: #007bff; color: white; font-weight: 600; }";
    html += ".file-table tr:nth-child(even) { background-color: #f9f9f9; }";
    html += "button { padding: 8px 12px; border: none; border-radius: 4px; color: white; cursor: pointer; transition: background-color 0.3s; }";
    html += ".btn-download { background-color: #28a745; }";
    html += ".btn-download:hover { background-color: #218838; }";
    html += ".btn-delete { background-color: #dc3545; }";
    html += ".btn-delete:hover { background-color: #c82333; }";
    
    // Loại bỏ CSS cho nút Submit
    // html += ".upload-form input[type='submit'] { background-color: #007bff; margin-left: 10px; padding: 8px 15px; }";
    // html += ".upload-form input[type='submit']:hover { background-color: #0056b3; }";
    
    html += "</style>";
    html += "</head><body>";
    
    html += "<h2>ESP32 SD Card File Manager (Async)</h2>";
    html += "<p><b>IP Address:</b> " + WiFi.localIP().toString() + "</p>";
    html += "<p>File list is automatically refreshed every 5 seconds.</p>";
    
    // Sửa tiêu đề để người dùng biết đã thay đổi
    html += "<h3>Upload File (Automatic Upload File)</h3>";
    
    // --- KHỐI ĐÃ SỬA: Xóa nút Submit và thêm JavaScript để tự động gửi form ---
    html += "<form id='uploadForm' class='upload-form' method='POST' action='/upload' enctype='multipart/form-data'>";
    // Thêm ID cho input file
    html += "<input type='file' name='upload' id='fileInput'>"; 
    // Đã xóa: <input type='submit' value='Upload'>
    html += "</form>";
    
    // Thêm JavaScript để tự động gửi form khi file được chọn
    html += "<script>";
    html += "document.getElementById('fileInput').addEventListener('change', function() {";
    html += "  document.getElementById('uploadForm').submit();"; // Tự động gửi form
    html += "});";
    html += "</script>";
    // ----------------------------------------------------------------------------------
    
    html += "<hr>";
    
    html += "<h3>File List</h3>";
    html += listFiles(true);
    
    html += "</body></html>";
    return html;
}

// Xử lý sự kiện Upload (Giữ nguyên, không thêm yield)
void handleUpload(AsyncWebServerRequest *request, String filename, size_t index, uint8_t *data, size_t len, bool final) {
    if (!index) {
        Serial.printf("UploadStart: %s\n", filename.c_str());
        if (!filename.startsWith("/")) filename = "/" + filename;
        
        if (SD.exists(filename)) SD.remove(filename);
        
        // KIỂM TRA: Mở file thành công hay không
        uploadFile = SD.open(filename, FILE_WRITE);
        if (!uploadFile) {
            Serial.println("LỖI: Không mở được file trên SD Card để ghi!");
            // Nếu không mở được, ta sẽ gửi lỗi HTTP 500 ở cuối hàm (final)
        }
    }

    if (uploadFile) {
        uploadFile.write(data, len);
    }

    if (final) {
        if (uploadFile) {
            uploadFile.close();
            Serial.printf("UploadEnd: %s, %u B\n", filename.c_str(), index + len);
            // GỬI PHẢN HỒI THÀNH CÔNG (REDIRECT)
            request->redirect("/"); 
        } else {
            // LỖI: Nếu uploadFile bị lỗi (ví dụ, không mở được ban đầu)
            request->send(500, "text/plain", "SD Card Write Error or File Open Failed.");
        }
    }
}

// Hàm khởi tạo Web Server (Giữ nguyên, không thêm yield)
void setupWebserver() {
    Serial.println("Connecting to WiFi...");
    WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
    
    int attempts = 0;
    while (WiFi.status() != WL_CONNECTED && attempts < 20) {
        delay(500);
        Serial.print(".");
        attempts++;
    }

    if (WiFi.status() == WL_CONNECTED) {
        Serial.println("");
        Serial.print("WiFi Connected! IP: ");
        Serial.println(WiFi.localIP());

        // 1. Route trang chủ
        server.on("/", HTTP_GET, [](AsyncWebServerRequest *request) {
            request->send(200, "text/html", indexHTML());
        });

        // 2. Route xử lý Upload
        // QUAN TRỌNG: Loại bỏ request->send(200) ở đây để handleUpload tự phản hồi
        server.on("/upload", HTTP_POST, [](AsyncWebServerRequest *request) {
            if (request->args() == 0) { 
                request->send(400, "text/plain", "No file selected");
            }
        }, handleUpload);

        // 3. Route xử lý Xóa file
        server.on("/delete", HTTP_GET, [](AsyncWebServerRequest *request) {
            if (request->hasParam("file")) {
                String filename = request->getParam("file")->value();
                if (SD.exists(filename)) {
                    SD.remove(filename);
                    Serial.println("Deleted: " + filename);
                }
            }
            request->redirect("/");
        });

        // 4. Route xử lý Download và phục vụ file tĩnh từ thẻ SD
        server.serveStatic("/", SD, "/");

        server.begin();
        Serial.println("Async HTTP Server started");
    } else {
        Serial.println("\nWiFi Connection Failed!");
    }
}

void handleWebserverClient() {
    // Không cần làm gì cả vì AsyncWebServer xử lý trong nền
}
