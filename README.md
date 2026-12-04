# Thiết bị mã hóa dữ liệu tự động AES-128 trên thiết bị nhúng

**FPGA DE10-Lite · ESP32 · Màn hình cảm ứng LVGL · Thẻ SD · Web server · Vân tay AS608**

*English summary:* a standalone file-encryption device. Files on an SD card are encrypted / decrypted block by block by a custom **AES-128 core written in Verilog** on an Intel MAX 10 FPGA (DE10-Lite). An ESP32 is the central controller (SD card over SPI, PKCS#7 padding, Wi-Fi web file manager, UART link to the FPGA); an ESP32-S3 touch LCD running LVGL is the user interface, and an AS608 fingerprint sensor unlocks the device.

![Mô hình thực tế của hệ thống](docs/images/hardware-photo.jpeg)

## Mục lục

- [Tổng quan hệ thống](#tổng-quan-hệ-thống)
- [Tính năng](#tính-năng)
- [Phần cứng và sơ đồ kết nối](#phần-cứng-và-sơ-đồ-kết-nối)
- [Thiết kế AES-128 trên FPGA](#thiết-kế-aes-128-trên-fpga)
- [Giao tiếp UART trên FPGA](#giao-tiếp-uart-trên-fpga)
- [Firmware ESP32](#firmware-esp32)
- [Giao diện người dùng](#giao-diện-người-dùng)
- [Kết quả thử nghiệm](#kết-quả-thử-nghiệm)
- [Cấu trúc repo](#cấu-trúc-repo)
- [Build và chạy](#build-và-chạy)
- [Hướng dẫn sử dụng](#hướng-dẫn-sử-dụng)
- [Hạn chế và hướng phát triển](#hạn-chế-và-hướng-phát-triển)

## Tổng quan hệ thống

![Sơ đồ khối hệ thống](docs/images/system-block-diagram.png)

Hệ thống gồm 6 khối, tất cả giao tiếp qua khối điều khiển:

| Khối | Phần cứng | Giao tiếp | Nhiệm vụ |
|---|---|---|---|
| Điều khiển | ESP32 DevKit V1 | — | Đọc file theo khối, gửi sang FPGA, nhận kết quả, ghi lại thẻ nhớ, xử lý padding và dọn dẹp file |
| Mã hóa / giải mã | FPGA DE10-Lite (Intel MAX 10) | UART 115200 | Thực hiện AES-128 hoàn toàn bằng phần cứng |
| Lưu trữ | Module thẻ MicroSD | SPI (HSPI) | Chứa file gốc, file mã hóa và file sau giải mã |
| Hiển thị | ESP32-S3 + LCD cảm ứng 3.5" | UART | Giao diện LVGL: chọn file, hiển thị trạng thái |
| Web | Web server trên ESP32 | HTTP / Wi-Fi | Tải lên, tải về, xóa, xem danh sách và dung lượng file |
| Bảo mật thiết bị | Cảm biến vân tay AS608 | UART | Chỉ người dùng có vân tay đã đăng ký mới mở khóa được thiết bị |

**Luồng xử lý:** người dùng xác thực vân tay → chọn file trên màn hình → ESP32 đọc file từ thẻ SD theo từng khối 16 byte, gửi kèm khóa và chế độ sang FPGA → FPGA mã hóa / giải mã và trả 16 byte kết quả → ESP32 ghi kết quả vào thẻ, xử lý hậu kỳ (bỏ padding, xóa file gốc) và báo trạng thái về màn hình.

## Tính năng

- Mã hóa và giải mã AES-128 bằng phần cứng, kết quả trùng khớp 100 % với vector chuẩn NIST FIPS 197.
- Xử lý file đa định dạng (văn bản, PDF, PNG) với đệm **PKCS#7**, file sau giải mã giống hệt file gốc.
- Quản lý file từ xa qua Wi-Fi, không cần tháo thẻ SD.
- Giao diện cảm ứng có màn hình chờ, biểu tượng ổ khóa cho file đã mã hóa và thông báo lỗi.
- Mở khóa thiết bị bằng vân tay.
- Tự dọn dẹp để bảo vệ dữ liệu: mã hóa xong thì xóa file gốc; giải mã xong thì xóa file mã hóa và file tạm; nếu lỗi thì giữ nguyên file nguồn và xóa file đầu ra dở dang.
- Chịu lỗi: timeout khi FPGA không phản hồi, tự khởi tạo lại thẻ SD khi mất kết nối, ghi log sự kiện ra Serial.
- Chi phí triển khai được kiểm soát dưới 800.000 VNĐ.

## Phần cứng và sơ đồ kết nối

| Tín hiệu | Chân ESP32 | Chức năng |
|---|---|---|
| DE10-Lite `PIN_V10` (rx) | TX2 — GPIO17 | ESP32 gửi dữ liệu tới FPGA |
| DE10-Lite `PIN_W10` (tx) | RX2 — GPIO16 | FPGA trả kết quả về ESP32 |
| DE10-Lite GND | GND | Nối đất chung |
| ESP32-S3 TX | GPIO5 | Nhận lệnh từ bo màn hình |
| ESP32-S3 RX | GPIO18 | Gửi trạng thái `A` / `E` tới bo màn hình |
| SD CS | GPIO25 | Chip Select |
| SD MOSI | GPIO26 | Master Out, Slave In |
| SD MISO | GPIO27 | Master In, Slave Out |
| SD SCK | GPIO14 | Serial Clock |
| AS608 TX | GPIO22 | Cảm biến gửi dữ liệu tới ESP32 |
| AS608 RX | GPIO23 | ESP32 gửi lệnh tới cảm biến |
| VCC | 3.3 V | Nguồn |

Trên FPGA: `clk` = `PIN_P11` (50 MHz), `reset` = `PIN_B8` (KEY0, tích cực mức thấp), `busy` = `PIN_A8` (LEDR0).

## Thiết kế AES-128 trên FPGA

Thiết kế module hóa bằng Verilog, mỗi chiều mã hóa / giải mã tách thành khối điều khiển (FSM) và khối dữ liệu.

| Mã hóa | Giải mã |
|---|---|
| ![Bộ mã hóa AES-128](docs/images/aes-encryption-architecture.png) | ![Bộ giải mã AES-128](docs/images/aes-decryption-architecture.png) |

| Module | File | Chức năng |
|---|---|---|
| Top | `Top_module.v` | FSM `IDLE → READ → AES → SEND`: nhận 33 byte qua UART, chạy AES, trả 16 byte |
| AES | `AES.v` | Chọn luồng mã hóa hoặc giải mã theo `mode` |
| Mã hóa | `AES_Encryption.v`, `Control_Encryption.v`, `Data_Encryption.v` | FSM phát các tín hiệu enable; datapath AddRoundKey → SubBytes → ShiftRows → MixColumns qua 10 vòng |
| Giải mã | `AES_Decryption.v`, `Control_Decryption.v`, `Data_Decryption.v` | Các phép biến đổi ngược InvSubBytes, InvShiftRows, InvMixColumns |
| Mở rộng khóa | `Key_extend.v`, `Module_g.v` | Sinh 44 word (w0–w43) với hàm G: RotWord, SubWord, XOR Rcon |
| S-box | `Select_Box.v`, `inv_Select_Box.v`, `Sub_bytes.v`, `inv_Sub_bytes.v` | S-box bằng logic `case`, 16 byte thay thế song song |
| MixColumns | `mix_col.v`, `inv_mix_col.v` | Nhân ma trận trong GF(2⁸); chiều ngược (×9, 11, 13, 14) dùng bảng tra |
| UART | `uart_rx_controller.v`, `uart_tx_controller.v` | 8N1, 115200 baud từ clock 50 MHz, lấy mẫu giữa bit, có bắt tay valid/ready |

### Tài nguyên sử dụng (Quartus Prime 17.1 Lite, MAX 10 `10M50DAF484C6GES`)

| Thiết kế | Logic elements | Thanh ghi | Bit nhớ / DSP |
|---|---|---|---|
| Lõi mã hóa | 14.841 (30 %) | 1.282 | 0 |
| Lõi giải mã | 22.867 (46 %) | 1.273 | 0 |
| **Toàn hệ thống** (mã hóa + giải mã + UART) | **37.125 / 49.760 (75 %)** | 2.479 | 0 |

![Mô phỏng mã hóa AES-128](docs/images/sim-encryption.png)

## Giao tiếp UART trên FPGA

Bộ UART được viết bằng Verilog trên FPGA (không dùng IP có sẵn), gồm bộ thu `uart_rx_controller.v` và bộ phát `uart_tx_controller.v`, khung truyền **8N1** (1 bit Start, 8 bit dữ liệu LSB trước, không parity, 1 bit Stop).

### Bộ tạo nhịp baud

Mỗi module dùng bộ đếm `cycle_cnt` chia clock hệ thống để tạo độ rộng một bit:

```
CYCLE = CLK_FRE × 1.000.000 / BAUD_RATE = 50.000.000 / 115.200 ≈ 434 chu kỳ clock / bit
```

`CLK_FRE` (MHz) và `BAUD_RATE` là tham số của module, nên đổi tốc độ baud chỉ cần đổi tham số khi khởi tạo. Thiết kế đã được thử nghiệm không lỗi từ 9600 đến 230400 baud.

### Bộ thu — `uart_rx_controller`

Chuyển tín hiệu nối tiếp trên `rx_pin` thành byte song song `rx_data[7:0]`, FSM 4 trạng thái:

| Trạng thái | Hoạt động |
|---|---|
| `S_IDLE` | `rx_pin` ở mức cao; phát hiện sườn xuống (1 → 0) thì chuyển sang `S_START` |
| `S_START` | Đếm hết một chu kỳ bit để xác nhận bit Start, lọc nhiễu |
| `S_REC_BYTE` | Lấy mẫu `rx_pin` ở **giữa mỗi bit** (`cycle_cnt = CYCLE/2 − 1`), ghi vào `rx_bits`, tăng `bit_cnt` cho đến khi đủ 8 bit |
| `S_STOP` | Kiểm tra bit Stop ở giữa bit; hợp lệ thì phát xung `rx_data_valid` trong một chu kỳ clock rồi về `S_IDLE` |

![Khung dữ liệu nhận qua UART](docs/images/uart-rx-frame.png)

![Mô phỏng bộ thu: trạng thái START và REC_BYTE](docs/images/sim-uart-rx.png)

### Bộ phát — `uart_tx_controller`

Chuyển byte song song `tx_data[7:0]` thành tín hiệu nối tiếp trên `tx_pin`, FSM 4 trạng thái:

| Trạng thái | Hoạt động |
|---|---|
| `S_IDLE` | `tx_pin` ở mức cao, `tx_data_ready = 1`; khi `tx_data_valid = 1` và `tx_en = 1` thì chốt dữ liệu vào `tx_data_latch`, bật `tx_busy` |
| `S_START` | Kéo `tx_pin` xuống 0 trong một chu kỳ bit |
| `S_SEND_BYTE` | Mỗi chu kỳ bit đưa `tx_data_latch[bit_cnt]` ra `tx_pin`, bắt đầu từ LSB |
| `S_STOP` | Đưa `tx_pin` về mức cao; hết chu kỳ bit thì `tx_busy = 0`, `tx_data_ready = 1` và về `S_IDLE` |

![Khung dữ liệu truyền qua UART](docs/images/uart-tx-frame.png)

![Mô phỏng bộ phát: trạng thái START và SEND_BYTE](docs/images/sim-uart-tx.png)

### Tín hiệu bắt tay với khối điều khiển

| Tín hiệu | Hướng (so với module UART) | Ý nghĩa |
|---|---|---|
| `rx_en` / `tx_en` | vào | Cho phép bộ thu / bộ phát hoạt động |
| `rx_data_valid` | ra | Đã nhận xong một byte hợp lệ |
| `tx_data_valid` | vào | `Top_module` yêu cầu gửi byte đang đặt trên `tx_data` |
| `tx_data_ready` | ra | Bộ phát rảnh, sẵn sàng nhận byte tiếp theo |
| `rx_busy` / `tx_busy` | ra | Đang trong một khung truyền |

### Khung giao dịch ESP32 ⇄ FPGA

| Chiều | Số byte | Nội dung |
|---|---|---|
| ESP32 → FPGA | 1 | Chế độ: `0x00` mã hóa, `0x01` giải mã |
| ESP32 → FPGA | 16 | Khối dữ liệu 128 bit |
| ESP32 → FPGA | 16 | Khóa AES 128 bit |
| FPGA → ESP32 | 16 | Khối kết quả |

`Top_module.v` điều phối giao dịch này bằng FSM `IDLE → READ → AES → SEND`: ở `IDLE` byte đầu tiên được lấy làm chế độ; `READ` đếm `count_byte` từ 1 đến 32 để ghép 16 byte dữ liệu rồi 16 byte khóa (byte cao trước); `AES` phát xung `aes_start` và chờ lõi AES hết bận; `SEND` gửi lần lượt 16 byte kết quả, mỗi byte chờ `tx_data_ready` trước khi gửi byte kế tiếp. Trong suốt giao dịch tín hiệu `busy` (LEDR0) ở mức cao.

## Firmware ESP32

Project PlatformIO (framework Arduino) trong `esp32-gateway/`.

| File | Nội dung |
|---|---|
| `src/main.cpp` | Vòng lặp nhận lệnh từ bo màn hình, gọi chu trình mã hóa / giải mã, trả `A` / `E` |
| `src/process.cpp` | `processFileWithFPGA`: đọc thẻ theo bộ đệm 4 KB, tách khối 16 byte, trao đổi với FPGA có timeout; `removePKCS7Padding`; dọn dẹp file |
| `src/sd_manager.cpp` | Thẻ SD trên HSPI; `ensureSDCardReady` kiểm tra và khởi tạo lại thẻ trước mọi thao tác đọc / ghi / xóa |
| `src/upload_file.cpp` | Web server `ESPAsyncWebServer`: danh sách, tải lên, tải về, xóa file |

| Mã hóa | Giải mã |
|---|---|
| ![Lưu đồ mã hóa](docs/images/flow-encrypt.png) | ![Lưu đồ giải mã](docs/images/flow-decrypt.png) |

**Lệnh từ bo màn hình (UART 115200):**

| Lệnh | Thao tác | File trên thẻ SD |
|---|---|---|
| `1` / `2` | Mã hóa / giải mã TEXT 1 | `/test1.dat` → `/ciphertext1.bin` → `/output1.dat` |
| `7` / `8` | Mã hóa / giải mã TEXT 2 | `/test2.dat` → `/ciphertext2.bin` → `/output2.dat` |
| `5` / `6` | Mã hóa / giải mã PNG | `/PNG.dat` → `/ciphertext3.bin` → `/output3.dat` |
| `3` / `4` | Mã hóa / giải mã PDF | `/PDF.dat` → `/ciphertext4.bin` → `/output4.dat` |

Phản hồi: `A` = thành công, `E` = lỗi (không tìm thấy file, timeout, lỗi thẻ nhớ).

## Giao diện người dùng

**Màn hình cảm ứng** — ESP32-S3 + LCD 3.5" (driver AXS15231B), thư viện LVGL. Màn hình chính có 4 file TEXT1, TEXT2, PDF, PNG; chạm một lần để mã hóa, file đã mã hóa hiện biểu tượng ổ khóa, chạm lần nữa để giải mã. Trong lúc xử lý hiển thị màn hình chờ.

![Giao diện LCD](docs/images/lcd-ui.png)

**Web quản lý file** — truy cập bằng địa chỉ IP của ESP32 trong mạng Wi-Fi nội bộ; trang tự làm mới mỗi 5 giây.

![Giao diện web](docs/images/web-file-manager.png)

## Kết quả thử nghiệm

**Độ chính xác AES-128 qua UART** (byte đầu là chế độ):

| Chế độ | Dữ liệu vào | Khóa | Kết quả | Đánh giá |
|---|---|---|---|---|
| Mã hóa | `3243F6A8885A308D313198A2E0370734` | `2B7E151628AED2A6ABF7158809CF4F3C` | `3925841D02DC09FBDC118597196A0B32` | Chính xác |
| Giải mã | `3925841D02DC09FBDC118597196A0B32` | `2B7E151628AED2A6ABF7158809CF4F3C` | `3243F6A8885A308D313198A2E0370734` | Chính xác |
| Mã hóa | `E0DFDEDDDCDBDAD9D8D7D6D5D4D3D2D1` | `100F0E0D0C0B0A090807060504030201` | `B0945689C8BAE437D2EBBE2C9925B249` | Chính xác |
| Giải mã | `B0945689C8BAE437D2EBBE2C9925B249` | `100F0E0D0C0B0A090807060504030201` | `E0DFDEDDDCDBDAD9D8D7D6D5D4D3D2D1` | Chính xác |

**Thời gian truyền 10 kB theo baud rate** (không lỗi ở mọi tốc độ):

| Baud rate | 9600 | 19200 | 38400 | 57600 | 115200 | 230400 |
|---|---|---|---|---|---|---|
| Thời gian | 26,6 s | 13,5 s | 6,6 s | 4,5 s | 2,2 s | 1,1 s |

**Thời gian mã hóa / giải mã file trên toàn hệ thống** (115200 baud, thẻ MicroSD 8 GB):

| Loại file | Mẫu nhỏ nhất | Mẫu lớn nhất | Tốc độ trung bình |
|---|---|---|---|
| DOCX | 233 byte — 0,05 s | 37.125 byte — 9,2 s | ≈ 4,23 kB/s |
| PDF | 500 byte — 0,5 s | 50.012 byte — 12,5 s | ≈ 4,2 kB/s |
| PNG | 1.510 byte — 0,3 s | 109.871 byte — 27,4 s | ≈ 4,1 kB/s |

Thời gian xử lý tăng tuyến tính theo dung lượng file; tốc độ trung bình khoảng **4 kB/s**, vượt yêu cầu đề ra (> 3 kB/s).

![Thời gian xử lý file PNG](docs/images/chart-png-time.png)

**Thời gian tải file lên qua web:** 500 byte — 0,1 s · 10 kB — 0,5 s · 100 kB — 2 s · 500 kB — 5 s · 1 MB — 7 s · 5 MB — 10 s.

## Cấu trúc repo

```
├── fpga/              Mã Verilog + project Quartus (AES128tichhop.qpf), testbench tb.v
├── esp32-gateway/     Firmware ESP32 điều khiển (PlatformIO): thẻ SD, UART, web server
├── esp32s3-lcd/       Firmware màn hình cảm ứng ESP32-S3 + LVGL (hiện mới có platformio.ini)
└── docs/images/       Hình ảnh từ báo cáo đồ án
```

> Mã nguồn giao diện LCD và phần xác thực vân tay AS608 chưa được đưa vào repo này.

## Build và chạy

**FPGA**

1. Mở `fpga/AES128tichhop.qpf` bằng Quartus Prime (17.1 Lite trở lên).
2. Biên dịch và nạp file `.sof` xuống DE10-Lite.

**ESP32**

1. Điền `WIFI_SSID` và `WIFI_PASSWORD` trong `esp32-gateway/src/upload_file.h`.
2. Biên dịch và nạp:
   ```bash
   cd esp32-gateway
   pio run -t upload
   pio device monitor
   ```
3. Địa chỉ IP của web server được in ra Serial sau khi kết nối Wi-Fi.

## Hướng dẫn sử dụng

1. **Mở khóa:** đặt ngón tay đã đăng ký lên cảm biến, giữ khoảng 1 giây; màn hình chuyển sang giao diện chính.
2. **Nạp file:** mở địa chỉ IP của ESP32 trên trình duyệt, tải file lên. File cần đổi tên theo các vị trí cố định `test1.dat`, `test2.dat`, `PNG.dat`, `PDF.dat` (tối đa 4 file). File lớn có thể chép trực tiếp vào thẻ bằng đầu đọc.
3. **Mã hóa:** chạm vào biểu tượng file trên màn hình. Khi xong, file hiện biểu tượng ổ khóa và trên web xuất hiện file `ciphertextN.bin`.
4. **Giải mã:** chạm vào file có ổ khóa. Khi xong, ổ khóa biến mất và trên web xuất hiện file `outputN.dat`.

## Hạn chế và hướng phát triển

| Hạn chế hiện tại | Hướng khắc phục |
|---|---|
| UART 115200 baud là nút thắt cổ chai (lý thuyết ≈ 11,5 kB/s), truyền kiểu stop-and-wait nên lõi AES thường xuyên chờ dữ liệu | Chuyển giao tiếp ESP32–FPGA sang SPI, áp dụng pipelining |
| Lõi AES trải phẳng 10 vòng, chiếm 75 % logic elements | Tái cấu trúc sang kiến trúc lặp (một khối vòng dùng lại 10 chu kỳ), mục tiêu dưới 30 % |
| Khóa 128 bit cố định trong firmware ESP32 | Nạp khóa động, sinh khóa theo phiên |
| Mỗi khối mã hóa độc lập (ECB), chưa có vector khởi tạo | Chuyển sang CBC với IV ngẫu nhiên |
| Web server dùng HTTP không mã hóa | Bổ sung lớp bảo vệ cho kết nối quản lý file |
| Chưa cảnh báo khi quét sai vân tay nhiều lần; mới hỗ trợ 4 vị trí file | Thêm còi cảnh báo, mở rộng sang video, audio, Excel… |
