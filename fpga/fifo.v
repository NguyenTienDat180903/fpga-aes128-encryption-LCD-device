`timescale 1ns / 1ps
module fifo
#(
    parameter DATA_WIDTH = 8,  // Độ rộng của 1 data (8 bit)
    parameter ADDR_WIDTH = 6   // Độ sâu (2^6 = 64)
)
(
    input  wire                  clk,
    input  wire                  reset,

    // Write Interface (Viết vào)
    input  wire [DATA_WIDTH-1:0] din,
    input  wire                  wr_en, // Tín hiệu 'viết'
    output wire                  full,  // Báo 'đầy'

    // Read Interface (Đọc ra)
    output wire [DATA_WIDTH-1:0] dout,
    input  wire                  rd_en, // Tín hiệu 'đọc'
    output wire                  empty  // Báo 'rỗng'
);

    localparam FIFO_DEPTH = 1 << ADDR_WIDTH; // 2^6 = 64

    reg [DATA_WIDTH-1:0] mem [0:FIFO_DEPTH-1];
    reg [ADDR_WIDTH-1:0] wr_ptr;
    reg [ADDR_WIDTH-1:0] rd_ptr;
    reg [ADDR_WIDTH:0]   data_count; 

    assign empty = (data_count == 0);
    assign full  = (data_count == FIFO_DEPTH);
    assign dout  = mem[rd_ptr];

    always @(posedge clk or negedge reset) begin
        if (~reset) begin
            wr_ptr <= 0;
        end else if (wr_en && !full) begin
            mem[wr_ptr] <= din;
            wr_ptr <= wr_ptr + 1;
        end
    end

    always @(posedge clk or negedge reset) begin
        if (~reset) begin
            rd_ptr <= 0;
        end else if (rd_en && !empty) begin
            rd_ptr <= rd_ptr + 1;
        end
    end

    always @(posedge clk or negedge reset) begin
        if (~reset) begin
            data_count <= 0;
        end else begin
            case ({wr_en && !full, rd_en && !empty})
                2'b00: data_count <= data_count; // Không đọc, không viết
                2'b01: data_count <= data_count - 1; // Chỉ đọc
                2'b10: data_count <= data_count + 1; // Chỉ viết
                2'b11: data_count <= data_count;     // Đọc và viết (giữ nguyên)
            endcase
        end
    end

endmodule