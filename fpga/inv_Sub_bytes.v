module inv_Sub_bytes(output [127:0] D_out, input [127:0] D_in);
	wire [127:0] inv_S_out;
	genvar i;
	generate
		for (i = 0;i < 16;i = i + 1) begin: Inverse
			inv_Select_Box inv_S1(inv_S_out[(8*i+7):8*i],D_in[(8*i+7):8*i]);
		end
	endgenerate
	assign D_out = inv_S_out;
endmodule