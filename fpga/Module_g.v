module Module_g(input [31:0] w, input [3:0] select,output [31:0] D_out);
	wire [31:0] shift_w;
	wire [7:0] S_wire;
	reg [7:0] RC;
	
	assign shift_w[31:24] = w[23:16];
	assign shift_w[23:16] = w[15:8];
	assign shift_w[15:8]  = w[7:0];
	assign shift_w[7:0]   = w[31:24];
	
	Select_Box S3(D_out[7:0],shift_w[7:0]);
	Select_Box S2(D_out[15:8], shift_w[15:8]);
	Select_Box S1(D_out[23:16], shift_w[23:16]);
	Select_Box S0(S_wire, shift_w[31:24]);
	
	always @(*) begin
		case (select)
			4'd1: RC = 8'h01;
			4'd2: RC = 8'h02;
			4'd3: RC = 8'h04;
			4'd4: RC = 8'h08;
			4'd5: RC = 8'h10;
			4'd6: RC = 8'h20;
			4'd7: RC = 8'h40;
			4'd8: RC = 8'h80;
			4'd9: RC = 8'h1B;
			4'd10: RC = 8'h36;
			default: RC = 8'h01;
		endcase
	end
	assign D_out[31:24] = S_wire ^ RC;
endmodule