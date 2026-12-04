module mix_col(
    output [127:0] data_out, 
    input [127:0] data_in
);
 
    wire [7:0] b [0:15];
    assign b[0]  = data_in[7:0];
    assign b[1]  = data_in[15:8];
    assign b[2]  = data_in[23:16];
    assign b[3]  = data_in[31:24];
    assign b[4]  = data_in[39:32];
    assign b[5]  = data_in[47:40];
    assign b[6]  = data_in[55:48];
    assign b[7]  = data_in[63:56];
    assign b[8]  = data_in[71:64];
    assign b[9]  = data_in[79:72];
    assign b[10] = data_in[87:80];
    assign b[11] = data_in[95:88];
    assign b[12] = data_in[103:96];
    assign b[13] = data_in[111:104];
    assign b[14] = data_in[119:112];
    assign b[15] = data_in[127:120];
 
    wire [7:0] c [0:15];
 
    assign c[0] = mul(b[3], 3) ^ mul(b[2], 1) ^ mul(b[1], 1) ^ mul(b[0], 2);
    assign c[1] = mul(b[3], 1) ^ mul(b[2], 1) ^ mul(b[1], 2) ^ mul(b[0], 3);
    assign c[2] = mul(b[3], 1) ^ mul(b[2], 2) ^ mul(b[1], 3) ^ mul(b[0], 1);
    assign c[3] = mul(b[3], 2) ^ mul(b[2], 3) ^ mul(b[1], 1) ^ mul(b[0], 1);
 
    assign c[4] = mul(b[7], 3) ^ mul(b[6], 1) ^ mul(b[5], 1) ^ mul(b[4], 2);
    assign c[5] = mul(b[7], 1) ^ mul(b[6], 1) ^ mul(b[5], 2) ^ mul(b[4], 3);
    assign c[6] = mul(b[7], 1) ^ mul(b[6], 2) ^ mul(b[5], 3) ^ mul(b[4], 1);
    assign c[7] = mul(b[7], 2) ^ mul(b[6], 3) ^ mul(b[5], 1) ^ mul(b[4], 1);
 
    assign c[8]  = mul(b[11], 3) ^ mul(b[10], 1) ^ mul(b[9], 1) ^ mul(b[8], 2);
    assign c[9]  = mul(b[11], 1) ^ mul(b[10], 1) ^ mul(b[9], 2) ^ mul(b[8], 3);
    assign c[10] = mul(b[11], 1) ^ mul(b[10], 2) ^ mul(b[9], 3) ^ mul(b[8], 1);
    assign c[11] = mul(b[11], 2) ^ mul(b[10], 3) ^ mul(b[9], 1) ^ mul(b[8], 1);
 
    assign c[12] = mul(b[15], 3) ^ mul(b[14], 1) ^ mul(b[13], 1) ^ mul(b[12], 2);
    assign c[13] = mul(b[15], 1) ^ mul(b[14], 1) ^ mul(b[13], 2) ^ mul(b[12], 3);
    assign c[14] = mul(b[15], 1) ^ mul(b[14], 2) ^ mul(b[13], 3) ^ mul(b[12], 1);
    assign c[15] = mul(b[15], 2) ^ mul(b[14], 3) ^ mul(b[13], 1) ^ mul(b[12], 1);
 
    assign data_out = { c[15], c[14], c[13], c[12],
                    c[11], c[10], c[9],  c[8],
                    c[7],  c[6],  c[5],  c[4],
                    c[3],  c[2],  c[1],  c[0] };
 
    function [7:0] mul;
      input [7:0] a;
      input [3:0] b;   
      reg [7:0] temp;
      begin
        case (b)
          1: begin
               mul = a;
             end
          2: begin
               temp = a << 1;
               if(a[7] == 1)
                  temp = temp ^ 8'h1B;
               mul = temp;
             end
          3: begin
               temp = a << 1;
               if(a[7] == 1)
                  temp = temp ^ 8'h1B;
               mul = temp ^ a;
             end
          default: begin
                     mul = 8'h00;
                   end
        endcase
      end
    endfunction

endmodule
