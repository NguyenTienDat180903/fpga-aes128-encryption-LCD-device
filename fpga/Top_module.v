`timescale 1ns / 1ps
module Top_module(
    input clk, reset,
    input rx,
    // input start, // <-- ĐÃ XÓA
    output tx,
    output reg busy
);
    parameter IDLE = 0, READ = 1, AES = 2, SEND = 3, NOTHING = 4;
    localparam S_INIT = 0, S_SET_DATA = 1, S_SET_VALID = 2, S_WAIT_ACCEPT = 3, S_WAIT_DONE = 4;

    reg rx_data_ready, tx_data_valid;
    wire rx_data_valid, tx_data_ready;
    reg flag, flag_0, flag_1;
    reg rx_en, tx_en;
    wire [7:0] rx_data;
    reg [7:0] tx_data;
    
    reg [127:0] data_in; 
    reg [127:0] key_in;
    wire [127:0] aes_dout;
    reg [7:0] count_byte; // Sẽ đếm từ 0 đến 32
    reg [3:0] state;
    reg aes_start;
    wire aes_busy;
    reg [2:0] send_sub_state;
    
    // Thêm 'mode'
    reg mode; // 0 = encrypt, 1 = decrypt
    
    // Debug regs
    reg [127:0] data_in_debug;
    reg [127:0] key_in_debug;
    reg [127:0] aes_dout_debug;

    uart_rx_controller #(
        .CLK_FRE(50),
        .BAUD_RATE(115200)
    ) r0 (
        .clk(clk),
        .rst_n(reset),
        .rx_data(rx_data),
        .rx_data_valid(rx_data_valid),
        .rx_data_ready(rx_data_ready),
        .rx_pin(rx),
        .rx_en(rx_en)
    );

    uart_tx_controller #(
        .CLK_FRE(50),
        .BAUD_RATE(115200)
    ) t0 (
        .clk(clk),
        .rst_n(reset),
        .tx_data(tx_data),
        .tx_data_valid(tx_data_valid),
        .tx_data_ready(tx_data_ready),
        .tx_pin(tx),
        .tx_en(tx_en)
    );

    AES aes_inst (
        .clock(clk),
        .reset(reset),
        .start(aes_start),
        .mode_in(mode), 
        .data_in(data_in), 
        .key_in(key_in),
        .busy(aes_busy),
        .Dout(aes_dout)
    );

    always @(posedge clk or negedge reset) begin
        if (~reset) begin
            rx_data_ready <= 0;
            tx_data_valid <= 0;
            aes_start <= 0;
            flag <= 0;
            flag_0 <= 0;
            flag_1 <= 0;
            rx_en <= 0;
            tx_en <= 0;
            tx_data <= 0;
            data_in <= 0;
            key_in <= 0;
            state <= IDLE;
            busy <= 0;
            count_byte <= 0;
            send_sub_state <= 0;
            mode <= 0;
            
            data_in_debug <= 0;
            key_in_debug <= 0;
            aes_dout_debug <= 0;
        end else begin
            case (state)
                IDLE: begin
                    // Reset tín hiệu và sẵn sàng nhận
                    rx_en <= 1;
                    rx_data_ready <= 1; // Báo cho RX module là ta sẵn sàng
                    busy <= 0;
                    aes_start <= 0;
                    tx_en <= 0;
                    tx_data_valid <= 0;
                    
                    // **SỬA LỖI:** Chờ byte đầu tiên (mode)
                    if (rx_data_valid) begin
                        $display("Time=%t, IDLE: Nhan byte dau tien (mode=%h), chuyen sang READ", $time, rx_data);
                        
                        // Xử lý byte đầu tiên ngay lập tức
                        mode <= rx_data[0];
                        
                        // Chuyển trạng thái
                        state <= READ;
                        busy <= 1;
                        count_byte <= 1; // Byte tiếp theo sẽ là byte 1 (data[127:120])
                        data_in <= 0;
                        key_in <= 0;
                        rx_data_ready <= 0; // Đã nhận, chờ xử lý
                    end
                end
                
                READ: begin
                    // Chờ byte 1 đến 32
                    if (rx_data_valid) begin
                        $display("Time=%t, READ: Nhan count_byte=%d, rx_data=%h", $time, count_byte, rx_data);
                        
                        // **SỬA LỖI:** case bắt đầu từ 1
                        case (count_byte)
                            // Bytes 1-16: Data In
                            1 : data_in[127:120] <= rx_data;
                            2 : data_in[119:112] <= rx_data;
                            3 : data_in[111:104] <= rx_data;
                            4 : data_in[103:96]  <= rx_data;
                            5 : data_in[95:88]   <= rx_data;
                            6 : data_in[87:80]   <= rx_data;
                            7 : data_in[79:72]   <= rx_data;
                            8 : data_in[71:64]   <= rx_data;
                            9 : data_in[63:56]   <= rx_data;
                            10: data_in[55:48]   <= rx_data;
                            11: data_in[47:40]   <= rx_data;
                            12: data_in[39:32]   <= rx_data;
                            13: data_in[31:24]   <= rx_data;
                            14: data_in[23:16]   <= rx_data;
                            15: data_in[15:8]    <= rx_data;
                            16: data_in[7:0]     <= rx_data;
                            
                            // Bytes 17-32: Key In
                            17: key_in[127:120]  <= rx_data;
                            18: key_in[119:112]  <= rx_data;
                            19: key_in[111:104]  <= rx_data;
                            20: key_in[103:96]   <= rx_data;
                            21: key_in[95:88]    <= rx_data;
                            22: key_in[87:80]    <= rx_data;
                            23: key_in[79:72]    <= rx_data;
                            24: key_in[71:64]    <= rx_data;
                            25: key_in[63:56]    <= rx_data;
                            26: key_in[55:48]    <= rx_data;
                            27: key_in[47:40]    <= rx_data;
                            28: key_in[39:32]    <= rx_data;
                            29: key_in[31:24]    <= rx_data;
                            30: key_in[23:16]    <= rx_data;
                            31: key_in[15:8]     <= rx_data;
                            32: key_in[7:0]      <= rx_data;
                        endcase
                        
                        count_byte <= count_byte + 1;
                        rx_data_ready <= 0; // Đã nhận, chờ xử lý
                        
                        // Cập nhật debug
                        if (count_byte == 16) begin // Sau byte cuối cùng của data_in
                            data_in_debug <= data_in;
                        end else if (count_byte == 32) begin // Sau byte cuối cùng của key_in
                            key_in_debug <= key_in;
                        end
                        
                        // Đã nhận đủ 33 bytes (index 0 ở IDLE, 1-32 ở đây)
                        if (count_byte == 32) begin 
                            rx_en <= 0; // Ngừng nhận
                            rx_data_ready <= 0; // Không yêu cầu thêm
                            state <= AES;
                            aes_start <= 1;
                            flag <= 1;
                        end
                        
                    end else if (~rx_data_valid && ~rx_data_ready) begin
                        // Nếu chưa xử lý xong byte trước đó, và chưa nhận byte mới
                        // thì báo là ta đã sẵn sàng cho byte tiếp theo.
                        // Chỉ làm điều này khi chưa nhận đủ.
                        if (count_byte <= 32) begin
                           rx_data_ready <= 1;
                        end
                    end
                end
                
                AES: begin
                    // Logic không đổi
                    if (flag) begin
                        aes_start <= 0;
                        flag_0 <= 1;
                        flag <= 0;
                    end
                    if (flag_0) begin
                        if (!aes_busy) begin
                            flag_0 <= 0;
                            flag_1 <= 1;
                            aes_dout_debug <= aes_dout;
                        end
                    end
                    if (flag_1) begin
                        flag_1 <= 0;
                        state <= SEND;
                        count_byte <= 0;
                        send_sub_state <= S_INIT;
                    end
                end
                
                SEND: begin
                    // Logic không đổi
                    tx_en <= 1;
                    case (send_sub_state)
                        S_INIT: begin
                            tx_data <= aes_dout[127:120]; 
                            send_sub_state <= S_SET_VALID;
                            $display("Time=%t, SEND: count_byte=%d, aes_dout=%h, tx_data=%h", 
                                     $time, count_byte, aes_dout, tx_data);
                        end
                        S_SET_DATA: begin
                            case (count_byte) // count_byte sẽ là 1..15
                                1 : tx_data <= aes_dout[119:112];
                                2 : tx_data <= aes_dout[111:104];
                                3 : tx_data <= aes_dout[103:96];
                                4 : tx_data <= aes_dout[95:88];
                                5 : tx_data <= aes_dout[87:80];
                                6 : tx_data <= aes_dout[79:72];
                                7 : tx_data <= aes_dout[71:64];
                                8 : tx_data <= aes_dout[63:56];
                                9 : tx_data <= aes_dout[55:48];
                                10: tx_data <= aes_dout[47:40];
                                11: tx_data <= aes_dout[39:32];
                                12: tx_data <= aes_dout[31:24];
                                13: tx_data <= aes_dout[23:16];
                                14: tx_data <= aes_dout[15:8];
                                15: tx_data <= aes_dout[7:0];
                            endcase
                            send_sub_state <= S_SET_VALID;
                            $display("Time=%t, SEND: count_byte=%d, tx_data=%h", $time, count_byte, tx_data);
                        end
                        S_SET_VALID: begin
                            tx_data_valid <= 1;
                            send_sub_state <= S_WAIT_ACCEPT;
                        end
                        S_WAIT_ACCEPT: begin
                            if (tx_data_ready == 0) begin
                                tx_data_valid <= 0;
                                send_sub_state <= S_WAIT_DONE;
                            end
                        end
                        S_WAIT_DONE: begin
                            if (tx_data_ready == 1) begin
                                if (count_byte < 15) begin
                                    count_byte <= count_byte + 1;
                                    send_sub_state <= S_SET_DATA;
                                end else begin
                                    state <= NOTHING;
                                    send_sub_state <= 0;
                                    busy <= 0; // **QUAN TRỌNG:** Báo hết bận
                                end
                            end
                        end
                    endcase
                end
                
                NOTHING: begin
                    // Logic không đổi
                    tx_en <= 0;
                    rx_en <= 0;
                    rx_data_ready <= 0;
                    tx_data_valid <= 0;
                    aes_start <= 0;
                    flag <= 0;
                    flag_0 <= 0;
                    flag_1 <= 0;
                    tx_data <= 0;
                    count_byte <= 0;
                    send_sub_state <= 0;
                    state <= IDLE; // Quay về IDLE để chờ giao dịch tiếp theo
                    busy <= 0;
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule