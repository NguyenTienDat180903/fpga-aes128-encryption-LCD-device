module Sub_bytes(
    output [127:0] data_out_sub, 
    input [127:0] data_in_sub
);
	wire [127:0] sub_out;
	
	genvar i;
	
	generate 
		for (i = 0;i < 16;i = i + 1) begin: BOX_S
			Select_Box S1(sub_out[(8*i+7):8*i],data_in_sub[(8*i+7):8*i]);
		end
	endgenerate 	
	
	assign data_out_sub = sub_out;
	
endmodule