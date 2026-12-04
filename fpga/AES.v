`timescale 1ns / 1ps

module AES (
    input clock, reset,
    input start,
    input mode_in,           // Cổng mới: 0 = Encrypt, 1 = Decrypt
    input [127:0] data_in,   // Đổi tên từ plain_text_in
    input [127:0] key_in,
    output reg busy,
    output reg [127:0] Dout
);
    reg encrypt, decrypt;
    wire done_encrypt;
    wire done_decrypt;
    wire [127:0] encrypt_out, decrypt_out;
    reg [15:0] delay_counter_en, delay_counter_de;
    // Các cờ trạng thái FSM đơn giản hóa
    reg encrypt_running;
    reg decrypt_running;
    reg [127:0] m_en, m_de; // Tín hiệu trung gian cho sub-module
    AES_Encryption AES_Encryption_inst0 (
        .clk(clock),
        .reset(reset),
        .start_en(encrypt),
        .data_text_in(m_en), // m_en sẽ nhận data_in khi mã hóa
        .data_key_in(key_in),
        .done_aes(done_encrypt),
        .data_out(encrypt_out)
    );

    AES_Decryption AES_Decryption_inst0 (
        .clock(clock),
        .reset(reset),
        .decrypt(decrypt),
        .encrypted_text_in(m_de), // m_de sẽ nhận data_in khi giải mã
        .master_key(key_in),
        .Dout(decrypt_out),
        .done(done_decrypt)
    );
    // FSM đã được viết lại hoàn toàn
    always @(posedge clock or negedge reset) begin
        if (!reset) begin
            busy <= 0;
            encrypt <= 0;
            decrypt <= 0;
            Dout <= 0;
            m_en <= 0;
            m_de <= 0;
            delay_counter_en <= 0;
            delay_counter_de <= 0;
            encrypt_running <= 0;
            decrypt_running <= 0;
        end else begin
            // Trạng thái chờ (Idle)
            if (!busy && start) begin
                busy <= 1;
                if (mode_in == 0) begin // Chế độ mã hóa
                    m_en <= data_in;    // Nạp data vào module encryption
                    encrypt <= 1;     // Bắt đầu encryption (xung 1-cycle)
                    encrypt_running <= 1; // Chuyển sang trạng thái running
                    decrypt_running <= 0;
                end else begin // Chế độ giải mã
                    m_de <= data_in;    // Nạp data vào module decryption
                    decrypt <= 1;     // Bắt đầu decryption (xung 1-cycle)
                    decrypt_running <= 1; // Chuyển sang trạng thái running
                    encrypt_running <= 0;
                end
            // Trạng thái đang chạy
            end else if (busy) begin
                if (encrypt_running) begin
                    encrypt <= 0; // Tắt xung start                   
                    // Chờ module con hoàn thành (sử dụng logic delay cũ của bạn)
                    if (delay_counter_en == 16'd41 && done_encrypt) begin
                        Dout <= encrypt_out; // Xuất kết quả
                        busy <= 0;           // Hoàn thành, quay về idle
                        encrypt_running <= 0;
                        delay_counter_en <= 0;
                    end else begin
                        delay_counter_en <= delay_counter_en + 16'd1;
                    end                    
                end else if (decrypt_running) begin
                    decrypt <= 0; // Tắt xung start                    
                    // Chờ module con hoàn thành (sử dụng logic delay cũ của bạn)
                    if (delay_counter_de == 16'd41 && done_decrypt) begin
                        Dout <= decrypt_out; // Xuất kết quả
                        busy <= 0;           // Hoàn thành, quay về idle
                        decrypt_running <= 0;
                        delay_counter_de <= 0;
                    end else begin
                        delay_counter_de <= delay_counter_de + 16'd1;
                    end
                end
            end
        end
    end
endmodule