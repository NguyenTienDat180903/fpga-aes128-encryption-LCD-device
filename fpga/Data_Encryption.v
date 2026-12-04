module Data_Encryption(
	output [127:0]data_out, 
	output reg count_10,
	input [127:0] data_key_in, data_text_in, 
	input enable_data, Round_0, enable_round, count_temp, enable_sub, enable_row, enable_col, enable_data_out, 
	input reset, clk);
	
	wire [127:0] round_in, sub_out, row_out, col_out, mux_out, data_in;
	wire [127:0] data_text, key, round_out, reg_sub_out, reg_row_out, reg_col_out;
	reg[127:0] data_text_temp, key_temp, round_out_temp, reg_sub_out_temp, reg_row_out_temp, reg_col_out_temp,data_out_temp;
	wire [127:0] key_r_out;
	wire [127:0] key_r [0:10];
	reg [3:0] delay_counter, count;
	reg flag;
 
	Sub_bytes sb0(
	   .data_out_sub(sub_out), 
	   .data_in_sub(round_out)
	);
	Key_extend Key_ext(
	.key_r0(key_r[0]),
	.key_r1(key_r[1]),
	.key_r2(key_r[2]), 
	.key_r3(key_r[3]), 
	.key_r4(key_r[4]), 
	.key_r5(key_r[5]), 
	.key_r6(key_r[6]), 
	.key_r7(key_r[7]),
	.key_r8(key_r[8]), 
	.key_r9(key_r[9]), 
	.key_r10(key_r[10]), 
	.key(key)
	);
 
	mix_col mc(
	.data_out(col_out),
	.data_in(reg_row_out)
	);
	
	assign data_out = data_out_temp;
	assign data_text = data_text_temp;
	assign round_out  = round_out_temp;
	assign reg_sub_out = reg_sub_out_temp;
	assign reg_row_out = reg_row_out_temp;
	assign reg_col_out = reg_col_out_temp;
	assign key = key_temp;
	 
	assign key_r_out = key_r[count];
	assign round_in = ((Round_0) ? data_text : reg_col_out) ^ key_r_out;
	assign data_in = reg_row_out ^ key_r_out;
	
	assign row_out[127:120] = reg_sub_out[127:120];
	assign row_out[119:112] = reg_sub_out[87:80];
	assign row_out[111:104] = reg_sub_out[47:40];
	assign row_out[103:96]  =  reg_sub_out[7:0];
	 
	assign row_out[95:88] = reg_sub_out[95:88];
	assign row_out[87:80] = reg_sub_out[55:48];
	assign row_out[79:72] = reg_sub_out[15:8];
	assign row_out[71:64] = reg_sub_out[103:96];
	 
	assign row_out[63:56] = reg_sub_out[63:56];
	assign row_out[55:48] = reg_sub_out[23:16];
	assign row_out[47:40] = reg_sub_out[111:104];
	assign row_out[39:32] = reg_sub_out[71:64];
			
	assign row_out[31:24] = reg_sub_out[31:24];
	assign row_out[23:16] = reg_sub_out[119:112];
	assign row_out[15:8]  =  reg_sub_out[79:72];
	assign row_out[7:0]   = reg_sub_out[39:32];
     always @(posedge clk or negedge reset) begin
		if (!reset) begin
			key_temp          <= 0;
			data_text_temp   <= 0;
			round_out_temp    <= 0;
			reg_sub_out_temp  <= 0;
			reg_row_out_temp  <= 0;
			reg_col_out_temp  <= 0;
			data_out_temp     <= 0;
		end else begin
		  if (enable_data) begin
			key_temp <= data_key_in;
			data_text_temp <= data_text_in;
		  end
		  if(enable_round)begin
		      round_out_temp <= round_in;
		  end
		  if(enable_sub)begin
		      reg_sub_out_temp <= sub_out;
		  end
		  if(enable_row)begin
		      reg_row_out_temp <= row_out;
		  end
		  if(enable_col)begin
		      reg_col_out_temp <= col_out;
		  end
		  if(enable_data_out)begin
		      data_out_temp <= data_in;
		  end
		end
	end

	always @(posedge clk or negedge reset) begin
		if (!reset) begin
			count <= 0;
			flag <= 0;
			delay_counter <= 0;
		end else if (count < 10) begin
			count <= count + count_temp;
			count_10 <= 1;
		end else begin
			flag <= 1;
			if (flag) begin
				if (delay_counter == 4'd3) begin
					delay_counter <= 0;
					count <= 0;
					flag <= 0;
				end else begin
					delay_counter <= delay_counter + 4'd1;
				end
			end
			count_10 <= 0;
		end
	end

endmodule