module uart_rx_controller
#(
    parameter CLK_FRE = 50,       
    parameter BAUD_RATE = 115200  
)
(
    input                 clk,             
    input                 rst_n,           
    output reg[7:0]       rx_data,         
    output reg            rx_data_valid,   
    input                 rx_data_ready,   // (Input này sẽ không còn được sử dụng, nhưng giữ lại cho tương thích)
    input                 rx_pin,
    input                 rx_en,
    output reg            rx_busy
);

localparam              CYCLE = CLK_FRE * 1000000 / BAUD_RATE;

// Xóa state S_DATA, FSM sẽ nhanh hơn
localparam              S_IDLE     = 1;
localparam              S_START    = 2;  
localparam              S_REC_BYTE = 3;  
localparam              S_STOP     = 4;  

reg[2:0]                state;
reg[2:0]                next_state;
reg                     rx_d0;             
reg                     rx_d1;           
wire                    rx_negedge;      
reg[7:0]                rx_bits;           
reg[15:0]               cycle_cnt;         
reg[2:0]                bit_cnt;         

assign rx_negedge = rx_d1 && ~rx_d0;

always@(posedge clk or negedge rst_n)
begin
    if(rst_n == 1'b0)
    begin
        rx_d0 <= 1'b0;
        rx_d1 <= 1'b0;    
    end
    else
    begin
        rx_d0 <= rx_pin;
        rx_d1 <= rx_d0;
    end
end


always@(posedge clk or negedge rst_n)
begin
    if(rst_n == 1'b0)
        state <= S_IDLE;
    else
        state <= next_state;
end

// === SỬA LỖI LOGIC 'rx_busy' (Làm cho nó đồng bộ) ===
always@(posedge clk or negedge rst_n)
begin
    if(rst_n == 1'b0)
        rx_busy <= 1'b0;
    else if (state == S_IDLE && next_state == S_START) // Bắt đầu bận
        rx_busy <= 1'b1;
    else if (state == S_STOP && next_state == S_IDLE) // Hết bận
        rx_busy <= 1'b0;
end

// === SỬA FSM (Loại bỏ S_DATA) ===
always@(*)
begin
    case(state)
        S_IDLE:
            if(rx_negedge && rx_en)
                next_state <= S_START;
            else
                next_state <= S_IDLE;
        S_START:
            if(cycle_cnt == CYCLE - 1) 
                next_state <= S_REC_BYTE;
            else
                next_state <= S_START;
        S_REC_BYTE:
            if(cycle_cnt == CYCLE - 1  && bit_cnt == 3'd7)   
                next_state <= S_STOP;
            else
                next_state <= S_REC_BYTE;
        S_STOP:
            if(cycle_cnt == CYCLE/2 - 1) // Lấy mẫu ở giữa stop bit
                next_state <= S_IDLE;    // <-- ĐI THẲNG VỀ IDLE
            else
                next_state <= S_STOP;
        // S_DATA: (ĐÃ BỊ XÓA)
        default:
            next_state <= S_IDLE;
    endcase
end

// === SỬA LOGIC 'rx_data_valid' (Pulse 1 chu kỳ) ===
always@(posedge clk or negedge rst_n)
begin
    if(rst_n == 1'b0)
        rx_data_valid <= 1'b0;
    // Báo 'valid' trong 1 chu kỳ clock ngay khi S_STOP xong
    else if(state == S_STOP && next_state == S_IDLE)
        rx_data_valid <= 1'b1;
    else
        rx_data_valid <= 1'b0;
end

always@(posedge clk or negedge rst_n)
begin
    if(rst_n == 1'b0)
        rx_data <= 8'd0;
    // Chốt (latch) dữ liệu ngay khi S_STOP xong
    else if(state == S_STOP && next_state == S_IDLE)
        rx_data <= rx_bits; 
end

always@(posedge clk or negedge rst_n)
begin
    if(rst_n == 1'b0)
        begin
            bit_cnt <= 3'd0;
        end
    else if(state == S_REC_BYTE)
        if(cycle_cnt == CYCLE - 1)
            bit_cnt <= bit_cnt + 3'd1;
        else
            bit_cnt <= bit_cnt;
    else
        bit_cnt <= 3'd0;
end

always@(posedge clk or negedge rst_n)
begin
    if(rst_n == 1'b0)
        cycle_cnt <= 16'd0;
    else if((state == S_REC_BYTE && cycle_cnt == CYCLE - 1) || next_state != state)
        cycle_cnt <= 16'd0;
    else
        cycle_cnt <= cycle_cnt + 16'd1;    
end
 
always@(posedge clk or negedge rst_n)
begin
    if(rst_n == 1'b0)
        rx_bits <= 8'd0;
    else if(state == S_REC_BYTE && cycle_cnt == CYCLE/2 - 1)
        rx_bits[bit_cnt] <= rx_pin;
    else
        rx_bits <= rx_bits; 
end
endmodule