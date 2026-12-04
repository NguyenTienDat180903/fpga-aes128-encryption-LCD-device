module Control_Decryption(output reg done, Round10, Round9, init, dec_count, en_round_out, en_reg_inv_row_out, en_reg_inv_sub_out, en_reg_inv_col_out, en_Dout,
	input decrypt, count_gt_0, count_eq_9, clock, reset);
	
	parameter S0 = 3'd0, S1 = 3'd1, S2 = 3'd2, S3 = 3'd3, S4 = 3'd4, S5 = 3'd5, S6 = 3'd6;
	reg [2:0] current, next;
	
	always @(posedge clock or negedge reset) begin
		if (!reset) begin
			current <= S0;
		end else begin
			current <= next;
		end
	end
	
	always @(*) begin
		next = current;
		done = 0;
		Round10 = 0;
		Round9 = 0;
		init = 0;
		dec_count = 0;
		en_round_out = 0;
		en_reg_inv_row_out = 0;
		en_reg_inv_sub_out = 0;
		en_Dout = 0;
		case (current)
			S0: begin
				if (decrypt) begin
					init = 1;
					next = S1;
				end
			end
			S1: begin
				Round10 = 1;
				en_round_out = 1;
				dec_count = 1;
				next = S2;
			end
			S2: begin
				if (count_eq_9) begin
					Round9 = 1;
				end
				en_reg_inv_row_out = 1;
				next = S3;
			end
			S3: begin
				en_reg_inv_sub_out = 1;
				next = S4;
			end
			S4: begin
				en_round_out = 1;
				next = S5;
			end
			S5: begin
				if (count_gt_0) begin
					en_reg_inv_col_out = 1;
					dec_count = 1;
					next = S2;
				end else begin
					en_Dout = 1;
					next = S6;
				end
			end
			S6: begin
				done = 1;
				if (decrypt) begin
					init = 1;
					next = S1;
				end
			end
		endcase
	end
endmodule