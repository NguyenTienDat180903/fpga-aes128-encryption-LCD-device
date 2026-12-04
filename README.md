# Automatic AES-128 Data Encryption Device on Embedded Hardware

**DE10-Lite FPGA · ESP32 · LVGL touch display · SD card · Web server · AS608 fingerprint sensor**

A standalone file-encryption device. Files on an SD card are encrypted and decrypted block by block by a custom **AES-128 core written in Verilog** on an Intel MAX 10 FPGA (DE10-Lite). An ESP32 is the central controller (SD card over SPI, PKCS#7 padding, Wi-Fi web file manager, UART link to the FPGA), an ESP32-S3 touch LCD running LVGL is the user interface, and an AS608 fingerprint sensor unlocks the device.

![Hardware prototype](docs/images/hardware-photo.jpeg)

## Table of contents

- [System overview](#system-overview)
- [Features](#features)
- [Hardware and wiring](#hardware-and-wiring)
- [AES-128 design on the FPGA](#aes-128-design-on-the-fpga)
- [UART on the FPGA](#uart-on-the-fpga)
- [ESP32 firmware](#esp32-firmware)
- [User interface](#user-interface)
- [Test results](#test-results)
- [Repository structure](#repository-structure)
- [Build and run](#build-and-run)
- [How to use](#how-to-use)
- [Limitations and future work](#limitations-and-future-work)

## System overview

![System block diagram](docs/images/system-block-diagram.png)

The system has six blocks, all connected through the controller:

| Block | Hardware | Interface | Role |
|---|---|---|---|
| Controller | ESP32 DevKit V1 | — | Reads files block by block, sends them to the FPGA, receives the result, writes it back to the card, handles padding and file cleanup |
| Encryption / decryption | DE10-Lite FPGA (Intel MAX 10) | UART 115200 | Runs AES-128 entirely in hardware |
| Storage | MicroSD card module | SPI (HSPI) | Holds the original, encrypted and decrypted files |
| Display | ESP32-S3 + 3.5" touch LCD | UART | LVGL interface: file selection and status |
| Web | Web server on the ESP32 | HTTP / Wi-Fi | Upload, download, delete, list files and sizes |
| Device security | AS608 fingerprint sensor | UART | Only a registered fingerprint can unlock the device |

**Data flow:** the user authenticates with a fingerprint → picks a file on the screen → the ESP32 reads the file from the SD card in 16-byte blocks and sends each one to the FPGA together with the key and the mode → the FPGA encrypts or decrypts it and returns 16 bytes → the ESP32 writes the result to the card, post-processes it (removes padding, deletes the source file) and reports the status to the display.

## Features

- Hardware AES-128 encryption and decryption; results match the NIST FIPS 197 test vectors 100 %.
- Handles multiple file types (text, PDF, PNG) with **PKCS#7** padding; the decrypted file is identical to the original.
- Remote file management over Wi-Fi, without removing the SD card.
- Touch interface with a loading screen, a lock icon on encrypted files and error reporting.
- Fingerprint unlock.
- Automatic cleanup to protect data: the source file is deleted after a successful encryption; the encrypted and temporary files are deleted after a successful decryption; on failure the source is kept and the partial output is removed.
- Fault handling: timeout when the FPGA does not respond, automatic SD card re-initialisation after a disconnect, event log on the serial port.
- Build cost kept under 800,000 VND.

## Hardware and wiring

| Signal | ESP32 pin | Function |
|---|---|---|
| DE10-Lite `PIN_V10` (rx) | TX2 — GPIO17 | ESP32 sends data to the FPGA |
| DE10-Lite `PIN_W10` (tx) | RX2 — GPIO16 | FPGA returns the result to the ESP32 |
| DE10-Lite GND | GND | Common ground |
| ESP32-S3 TX | GPIO5 | Commands from the display board |
| ESP32-S3 RX | GPIO18 | Status `A` / `E` to the display board |
| SD CS | GPIO25 | Chip Select |
| SD MOSI | GPIO26 | Master Out, Slave In |
| SD MISO | GPIO27 | Master In, Slave Out |
| SD SCK | GPIO14 | Serial Clock |
| AS608 TX | GPIO22 | Sensor sends data to the ESP32 |
| AS608 RX | GPIO23 | ESP32 sends commands to the sensor |
| VCC | 3.3 V | Power |

On the FPGA: `clk` = `PIN_P11` (50 MHz), `reset` = `PIN_B8` (KEY0, active low), `busy` = `PIN_A8` (LEDR0).

## AES-128 design on the FPGA

A modular Verilog design; each direction (encryption, decryption) is split into a controller (FSM) and a datapath.

| Encryption | Decryption |
|---|---|
| ![AES-128 encryption core](docs/images/aes-encryption-architecture.png) | ![AES-128 decryption core](docs/images/aes-decryption-architecture.png) |

| Module | Files | Function |
|---|---|---|
| Top | `Top_module.v` | FSM `IDLE → READ → AES → SEND`: receives 33 bytes over UART, runs AES, returns 16 bytes |
| AES | `AES.v` | Selects the encryption or decryption path according to `mode` |
| Encryption | `AES_Encryption.v`, `Control_Encryption.v`, `Data_Encryption.v` | FSM issuing the enable signals; datapath AddRoundKey → SubBytes → ShiftRows → MixColumns over 10 rounds |
| Decryption | `AES_Decryption.v`, `Control_Decryption.v`, `Data_Decryption.v` | Inverse transformations InvSubBytes, InvShiftRows, InvMixColumns |
| Key expansion | `Key_extend.v`, `Module_g.v` | Generates 44 words (w0–w43) with the G function: RotWord, SubWord, Rcon XOR |
| S-box | `Select_Box.v`, `inv_Select_Box.v`, `Sub_bytes.v`, `inv_Sub_bytes.v` | S-box as `case` logic, 16 bytes substituted in parallel |
| MixColumns | `mix_col.v`, `inv_mix_col.v` | Matrix multiplication in GF(2⁸); the inverse (×9, 11, 13, 14) uses lookup tables |
| UART | `uart_rx_controller.v`, `uart_tx_controller.v` | 8N1, 115200 baud from the 50 MHz clock, mid-bit sampling, valid/ready handshake |

### Resource usage (Quartus Prime 17.1 Lite, MAX 10 `10M50DAF484C6GES`)

| Design | Logic elements | Registers | Memory bits / DSP |
|---|---|---|---|
| Encryption core | 14,841 (30 %) | 1,282 | 0 |
| Decryption core | 22,867 (46 %) | 1,273 | 0 |
| **Full system** (encryption + decryption + UART) | **37,125 / 49,760 (75 %)** | 2,479 | 0 |

![AES-128 encryption simulation](docs/images/sim-encryption.png)

## UART on the FPGA

The UART is written in Verilog on the FPGA (no vendor IP). It consists of a receiver, `uart_rx_controller.v`, and a transmitter, `uart_tx_controller.v`, using an **8N1** frame (1 start bit, 8 data bits LSB first, no parity, 1 stop bit).

### Baud rate generator

Each module uses a counter, `cycle_cnt`, to divide the system clock down to one bit period:

```
CYCLE = CLK_FRE × 1,000,000 / BAUD_RATE = 50,000,000 / 115,200 ≈ 434 clock cycles per bit
```

`CLK_FRE` (MHz) and `BAUD_RATE` are module parameters, so changing the baud rate only requires changing the parameters at instantiation. The design was tested without errors from 9600 to 230400 baud.

### Receiver — `uart_rx_controller`

Converts the serial signal on `rx_pin` into a parallel byte `rx_data[7:0]` with a 4-state FSM:

| State | Behaviour |
|---|---|
| `S_IDLE` | `rx_pin` is high; a falling edge (1 → 0) moves to `S_START` |
| `S_START` | Counts one full bit period to confirm the start bit and reject glitches |
| `S_REC_BYTE` | Samples `rx_pin` in the **middle of each bit** (`cycle_cnt = CYCLE/2 − 1`), stores it in `rx_bits` and increments `bit_cnt` until 8 bits are received |
| `S_STOP` | Checks the stop bit at mid-bit; if valid, pulses `rx_data_valid` for one clock cycle and returns to `S_IDLE` |

![UART receive frame](docs/images/uart-rx-frame.png)

![Receiver simulation: START and REC_BYTE states](docs/images/sim-uart-rx.png)

### Transmitter — `uart_tx_controller`

Converts a parallel byte `tx_data[7:0]` into a serial signal on `tx_pin` with a 4-state FSM:

| State | Behaviour |
|---|---|
| `S_IDLE` | `tx_pin` is high, `tx_data_ready = 1`; when `tx_data_valid = 1` and `tx_en = 1` the byte is latched into `tx_data_latch` and `tx_busy` is set |
| `S_START` | Drives `tx_pin` low for one bit period |
| `S_SEND_BYTE` | Each bit period puts `tx_data_latch[bit_cnt]` on `tx_pin`, starting with the LSB |
| `S_STOP` | Drives `tx_pin` high; at the end of the bit period sets `tx_busy = 0`, `tx_data_ready = 1` and returns to `S_IDLE` |

![UART transmit frame](docs/images/uart-tx-frame.png)

![Transmitter simulation: START and SEND_BYTE states](docs/images/sim-uart-tx.png)

### Handshake signals with the control logic

| Signal | Direction (relative to the UART module) | Meaning |
|---|---|---|
| `rx_en` / `tx_en` | in | Enables the receiver / transmitter |
| `rx_data_valid` | out | A valid byte has been received |
| `tx_data_valid` | in | `Top_module` requests transmission of the byte on `tx_data` |
| `tx_data_ready` | out | Transmitter is idle and ready for the next byte |
| `rx_busy` / `tx_busy` | out | A frame is in progress |

### ESP32 ⇄ FPGA transaction frame

| Direction | Bytes | Content |
|---|---|---|
| ESP32 → FPGA | 1 | Mode: `0x00` encrypt, `0x01` decrypt |
| ESP32 → FPGA | 16 | 128-bit data block |
| ESP32 → FPGA | 16 | 128-bit AES key |
| FPGA → ESP32 | 16 | Result block |

`Top_module.v` coordinates this transaction with the FSM `IDLE → READ → AES → SEND`: in `IDLE` the first byte is taken as the mode; `READ` counts `count_byte` from 1 to 32 to assemble 16 data bytes and then 16 key bytes (most significant byte first); `AES` pulses `aes_start` and waits for the AES core to finish; `SEND` transmits the 16 result bytes one at a time, waiting for `tx_data_ready` before each next byte. The `busy` signal (LEDR0) stays high for the whole transaction.

## ESP32 firmware

PlatformIO project (Arduino framework) in `esp32-gateway/`.

| File | Content |
|---|---|
| `src/main.cpp` | Loop that receives commands from the display board, runs the encryption / decryption cycle and replies `A` / `E` |
| `src/process.cpp` | `processFileWithFPGA`: reads the card through a 4 KB buffer, splits it into 16-byte blocks, exchanges them with the FPGA with a timeout; `removePKCS7Padding`; file cleanup |
| `src/sd_manager.cpp` | SD card on HSPI; `ensureSDCardReady` checks and re-initialises the card before every read / write / delete |
| `src/upload_file.cpp` | `ESPAsyncWebServer` web server: list, upload, download and delete files |

| Encryption | Decryption |
|---|---|
| ![Encryption flowchart](docs/images/flow-encrypt.png) | ![Decryption flowchart](docs/images/flow-decrypt.png) |

**Commands from the display board (UART 115200):**

| Command | Action | Files on the SD card |
|---|---|---|
| `1` / `2` | Encrypt / decrypt TEXT 1 | `/test1.dat` → `/ciphertext1.bin` → `/output1.dat` |
| `7` / `8` | Encrypt / decrypt TEXT 2 | `/test2.dat` → `/ciphertext2.bin` → `/output2.dat` |
| `5` / `6` | Encrypt / decrypt PNG | `/PNG.dat` → `/ciphertext3.bin` → `/output3.dat` |
| `3` / `4` | Encrypt / decrypt PDF | `/PDF.dat` → `/ciphertext4.bin` → `/output4.dat` |

Reply: `A` = success, `E` = error (file not found, timeout, SD card failure).

## User interface

**Touch display** — ESP32-S3 + 3.5" LCD (AXS15231B driver) with LVGL. The home screen shows four files: TEXT1, TEXT2, PDF, PNG. Tap once to encrypt; an encrypted file shows a lock icon; tap it again to decrypt. A loading screen is shown while processing.

![LCD interface](docs/images/lcd-ui.png)

**Web file manager** — reached at the ESP32's IP address on the local Wi-Fi network; the page refreshes every 5 seconds.

![Web interface](docs/images/web-file-manager.png)

## Test results

**AES-128 correctness over UART:**

| Mode | Input | Key | Output | Result |
|---|---|---|---|---|
| Encrypt | `3243F6A8885A308D313198A2E0370734` | `2B7E151628AED2A6ABF7158809CF4F3C` | `3925841D02DC09FBDC118597196A0B32` | Correct |
| Decrypt | `3925841D02DC09FBDC118597196A0B32` | `2B7E151628AED2A6ABF7158809CF4F3C` | `3243F6A8885A308D313198A2E0370734` | Correct |
| Encrypt | `E0DFDEDDDCDBDAD9D8D7D6D5D4D3D2D1` | `100F0E0D0C0B0A090807060504030201` | `B0945689C8BAE437D2EBBE2C9925B249` | Correct |
| Decrypt | `B0945689C8BAE437D2EBBE2C9925B249` | `100F0E0D0C0B0A090807060504030201` | `E0DFDEDDDCDBDAD9D8D7D6D5D4D3D2D1` | Correct |

**Time to transfer 10 kB at each baud rate** (no errors at any rate):

| Baud rate | 9600 | 19200 | 38400 | 57600 | 115200 | 230400 |
|---|---|---|---|---|---|---|
| Time | 26.6 s | 13.5 s | 6.6 s | 4.5 s | 2.2 s | 1.1 s |

**End-to-end file encryption / decryption time** (115200 baud, 8 GB MicroSD card):

| File type | Smallest sample | Largest sample | Average throughput |
|---|---|---|---|
| DOCX | 233 bytes — 0.05 s | 37,125 bytes — 9.2 s | ≈ 4.23 kB/s |
| PDF | 500 bytes — 0.5 s | 50,012 bytes — 12.5 s | ≈ 4.2 kB/s |
| PNG | 1,510 bytes — 0.3 s | 109,871 bytes — 27.4 s | ≈ 4.1 kB/s |

Processing time grows linearly with file size; average throughput is about **4 kB/s**, above the 3 kB/s requirement.

![PNG processing time](docs/images/chart-png-time.png)

**Web upload time:** 500 bytes — 0.1 s · 10 kB — 0.5 s · 100 kB — 2 s · 500 kB — 5 s · 1 MB — 7 s · 5 MB — 10 s.

## Repository structure

```
├── fpga/              Verilog sources + Quartus project (AES128tichhop.qpf), testbench tb.v
├── esp32-gateway/     ESP32 controller firmware (PlatformIO): SD card, UART, web server
├── esp32s3-lcd/       ESP32-S3 + LVGL touch display firmware (platformio.ini only for now)
└── docs/images/       Figures and diagrams
```

> The LCD interface source code and the AS608 fingerprint code are not included in this repository yet.

## Build and run

**FPGA**

1. Open `fpga/AES128tichhop.qpf` in Quartus Prime (17.1 Lite or newer).
2. Compile and program the DE10-Lite with the generated `.sof` file.

**ESP32**

1. Set `WIFI_SSID` and `WIFI_PASSWORD` in `esp32-gateway/src/upload_file.h`.
2. Build and upload:
   ```bash
   cd esp32-gateway
   pio run -t upload
   pio device monitor
   ```
3. The web server's IP address is printed on the serial port once Wi-Fi is connected.

## How to use

1. **Unlock:** place a registered finger on the sensor for about 1 second; the display switches to the home screen.
2. **Load files:** open the ESP32's IP address in a browser and upload files. Files must be renamed to the fixed slots `test1.dat`, `test2.dat`, `PNG.dat`, `PDF.dat` (up to 4 files). Large files can be copied straight to the card with a card reader.
3. **Encrypt:** tap the file icon on the display. When it finishes, the file shows a lock icon and a `ciphertextN.bin` file appears on the web page.
4. **Decrypt:** tap a file with a lock icon. When it finishes, the lock disappears and an `outputN.dat` file appears on the web page.

## Limitations and future work

| Current limitation | Planned improvement |
|---|---|
| The 115200-baud UART is the bottleneck (≈ 11.5 kB/s in theory), and the stop-and-wait exchange leaves the AES core idle most of the time | Move the ESP32–FPGA link to SPI and add pipelining |
| The AES core is unrolled over 10 rounds and uses 75 % of the logic elements | Restructure to an iterative architecture (one round block reused for 10 cycles), targeting under 30 % |
| The 128-bit key is fixed in the ESP32 firmware | Dynamic key loading, per-session key generation |
| Each block is encrypted independently (ECB), with no initialisation vector | Switch to CBC with a random IV |
| The web server uses unencrypted HTTP | Add protection for the file-management connection |
| No alarm after repeated failed fingerprint attempts; only 4 file slots | Add a warning buzzer, extend to video, audio, Excel… |
