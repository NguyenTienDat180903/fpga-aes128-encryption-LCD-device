module Control_Encryption(
	output reg done, enable_data, Round_0, enable_round, count_temp, enable_sub, enable_row, enable_col, enable_data_out,
	input count_10, start_en, clk, reset
);
	
	reg [2:0] state, state_next;
		
	parameter state_0 = 3'd0,
	          state_1 = 3'd1,
	          state_2 = 3'd2,
	          state_3 = 3'd3,
	          state_4 = 3'd4,
	          state_5 = 3'd5,
	          state_6 = 3'd6;
	 
	
	always @(posedge clk or negedge reset) begin
		if (!reset) begin
			state <= state_0;
		end else begin
			state <= state_next;
		end
	end
	
	always @(*) begin
		state_next = state;
		done = 0;
		enable_data = 0;
		enable_round = 0;
		count_temp = 0;
		enable_sub = 0;
		enable_row = 0;
		enable_col = 0;
		enable_data_out = 0;
		Round_0 = 0;
		case (state) 
			state_0: begin
				if (start_en) begin
					enable_data = 1;
					state_next = state_1;
				end
			end
			state_1: begin
				Round_0 = 1;
				enable_round = 1;
				count_temp = 1;
				state_next = state_2;
			end
			state_2: begin
				enable_sub = 1;
				state_next = state_3;
			end
			state_3: begin
				enable_row = 1;
				if (count_10) begin
					state_next = state_4;
				end else begin
					state_next = state_5;
				end
			end
			state_4: begin
				enable_col = 1;
				state_next = state_5;
			end
			state_5: begin
				if (count_10) begin
					enable_round = 1;
					count_temp = 1;
					state_next = state_2;
				end else begin
					enable_data_out = 1;
					state_next = state_6;
				end
			end
			state_6: begin
				done = 1;
				if (start_en) begin
					enable_data = 1;
					state_next = state_1;
				end
			end
		endcase
	end
endmodule