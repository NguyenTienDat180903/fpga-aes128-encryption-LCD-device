module AES_Encryption(
    input clk,reset,start_en,
    input [127:0] data_text_in,data_key_in,
    output done_aes,
    output [127:0] data_out
); 

	wire enable_data, Round_0, enable_round, count_temp, enable_sub, enable_row, enable_col, enable_data_out, count_10;
	
	Control_Encryption c_en(
	.done(done_aes), 
	.enable_data(enable_data), 
	.Round_0(Round_0), 
	.enable_round(enable_round), 
	.count_temp(count_temp), 
	.enable_sub(enable_sub), 
	.enable_row(enable_row), 
	.enable_col(enable_col), 
	.enable_data_out(enable_data_out), 
	.count_10(count_10), 
	.start_en(start_en), 
	.clk(clk), 
	.reset(reset)
	);
	
	Data_Encryption d_en(
	.data_out(data_out), 
	.count_10(count_10), 
	.data_key_in(data_key_in), 
	.data_text_in(data_text_in), 
	.enable_data(enable_data), 
	.Round_0(Round_0), 
	.enable_round(enable_round), 
	.count_temp(count_temp), 
	.enable_sub(enable_sub), 
	.enable_row(enable_row), 
	.enable_col(enable_col), 
	.enable_data_out(enable_data_out), 
	.reset(reset), 
	.clk(clk)
	); 
endmodule