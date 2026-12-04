`timescale 1ns / 1ps
module tb;

	reg clk;
	reg reset;
	reg rx;
	wire tx;
	wire busy;
	integer i;
	
	reg [7:0] rcvd_byte;

	Top_module uut (
		.clk(clk),
		.reset(reset),
		.rx(rx),
		.tx(tx),
		.busy(busy)
	);

	initial clk = 0;
	always #10 clk = ~clk; // 50 MHz

	localparam BAUD_CYCLES = 434;	
	localparam RX_TIMEOUT_CYCLES = 250000; 

	// Task gửi UART
	task uart_send_byte;
		input [7:0] data;
		integer j;
		begin
			rx = 0; // Start bit
			repeat(BAUD_CYCLES) @(posedge clk);
			for (j = 0; j < 8; j = j + 1) begin
				rx = data[j];
				repeat(BAUD_CYCLES) @(posedge clk);
			end
			rx = 1; // Stop bit
			repeat(BAUD_CYCLES) @(posedge clk);
		end
	endtask

	// Task nhận UART
	task uart_receive_byte;
		output reg [7:0] data;
		integer j;
		integer timeout_count;
		begin
			data = 8'h00;
			timeout_count = 0;
			// $display("Time=%t: [RX_TASK] Waiting for start bit (tx=0)...", $time);
			
			while (tx == 1 && timeout_count < RX_TIMEOUT_CYCLES) begin
				@(posedge clk);
				timeout_count = timeout_count + 1;
			end
			
			if (timeout_count >= RX_TIMEOUT_CYCLES) begin
				$display("ERROR: Time=%t: [RX_TASK] Timeout waiting for start bit!", $time);
				data = 8'hXX;
			end else begin
				// $display("Time=%t: [RX_TASK] Start bit detected.", $time);
				repeat(BAUD_CYCLES + BAUD_CYCLES / 2) @(posedge clk);
				
				for (j = 0; j < 8; j = j + 1) begin
					data[j] = tx;
					if (j < 7) begin
						repeat(BAUD_CYCLES) @(posedge clk);
					end
				end
				
				repeat(BAUD_CYCLES) @(posedge clk);
				if (tx != 1) begin
					$display("ERROR: Time=%t: [RX_TASK] Stop bit not 1!", $time);
				end
				
				// $display("Time=%t: [RX_TASK] Byte received: %h", $time, data);
				repeat(BAUD_CYCLES / 2) @(posedge clk);
			end
		end
	endtask

	// =================================================================
	// BLOCK 1: STIMULUS (GỬI DỮ LIỆU)
	// =================================================================
	initial begin
		$display("Time=%t: [STIMULUS] Starting simulation.", $time);
		reset = 0; // Active-low reset
		rx = 1;
		#100;
		reset = 1; // De-assert reset
		#50;

		// --- Test 1: Encrypt ---
		$display("--------------------------------------------------");
		$display("Time=%t: [STIMULUS] Starting Test 1 (ENCRYPT)", $time);
		#100;

		// Gửi Mode = 0 (Encrypt)
		uart_send_byte(8'h00); 
		
		// Plaintext: 112233445566778899AABBCCDDEEFF00
		uart_send_byte(8'h11); uart_send_byte(8'h22); uart_send_byte(8'h33); uart_send_byte(8'h44);
		uart_send_byte(8'h55); uart_send_byte(8'h66); uart_send_byte(8'h77); uart_send_byte(8'h88);
		uart_send_byte(8'h99); uart_send_byte(8'hAA); uart_send_byte(8'hBB); uart_send_byte(8'hCC);
		uart_send_byte(8'hDD); uart_send_byte(8'hEE); uart_send_byte(8'hFF); uart_send_byte(8'h00);
		
		// Key: 102030405060708090A0B0C0D0E0F000
		uart_send_byte(8'h10); uart_send_byte(8'h20); uart_send_byte(8'h30); uart_send_byte(8'h40);
		uart_send_byte(8'h50); uart_send_byte(8'h60); uart_send_byte(8'h70); uart_send_byte(8'h80);
		uart_send_byte(8'h90); uart_send_byte(8'hA0); uart_send_byte(8'hB0); uart_send_byte(8'hC0);
		uart_send_byte(8'hD0); uart_send_byte(8'hE0); uart_send_byte(8'hF0); uart_send_byte(8'h00);
		
		$display("Time=%t: [STIMULUS] Finished sending 33 bytes for Test 1.", $time);
		wait(!busy);
		$display("Time=%t: [STIMULUS] Test 1 complete (busy=0).", $time);
		#20000; 

		// --- Test 2: Decrypt ---
		$display("--------------------------------------------------");
		$display("Time=%t: [STIMULUS] Starting Test 2 (DECRYPT)", $time);
		#100;

		// Gửi Mode = 1 (Decrypt)
		uart_send_byte(8'h01); 

		// --- DỮ LIỆU MỚI ---
		// Ciphertext: e2e1bbf2ece68c8ac69cef1bd6503301
		uart_send_byte(8'hE2); uart_send_byte(8'hE1); uart_send_byte(8'hBB); uart_send_byte(8'hF2);
		uart_send_byte(8'hEC); uart_send_byte(8'hE6); uart_send_byte(8'h8C); uart_send_byte(8'h8A);
		uart_send_byte(8'hC6); uart_send_byte(8'h9C); uart_send_byte(8'hEF); uart_send_byte(8'h1B);
		uart_send_byte(8'hD6); uart_send_byte(8'h50); uart_send_byte(8'h33); uart_send_byte(8'h01);

		// --- KEY MỚI (Giống Test 1) ---
		// Key: 102030405060708090A0B0C0D0E0F000
		uart_send_byte(8'h10); uart_send_byte(8'h20); uart_send_byte(8'h30); uart_send_byte(8'h40);
		uart_send_byte(8'h50); uart_send_byte(8'h60); uart_send_byte(8'h70); uart_send_byte(8'h80);
		uart_send_byte(8'h90); uart_send_byte(8'hA0); uart_send_byte(8'hB0); uart_send_byte(8'hC0);
		uart_send_byte(8'hD0); uart_send_byte(8'hE0); uart_send_byte(8'hF0); uart_send_byte(8'h00);

		$display("Time=%t: [STIMULUS] Finished sending 33 bytes for Test 2.", $time);
		wait(!busy);
		$display("Time=%t: [STIMULUS] Test 2 complete (busy=0).", $time);
		#20000; 

		$display("--------------------------------------------------");
		$display("Time=%t: [STIMULUS] Simulation finished.", $time);
		$stop;
	end

	// =================================================================
	// BLOCK 2: RESPONSE (NHẬN DỮ LIỆU)
	// =================================================================
	initial begin
		wait(reset == 1);	

		// --- Nhận Test 1 ---
		wait(busy == 1);	
		$display("Time=%t: [RECEIVER] Test 1 is processing...", $time);
		for (i = 0; i < 16; i = i + 1) begin
			uart_receive_byte(rcvd_byte);
			$display("Test 1 - Received byte %2d: %h", i, rcvd_byte);
		end
		wait(busy == 0);

		// --- Nhận Test 2 ---
		wait(busy == 1);	
		$display("Time=%t: [RECEIVER] Test 2 is processing...", $time);
		for (i = 0; i < 16; i = i + 1) begin
			uart_receive_byte(rcvd_byte);
			$display("Test 2 - Received byte %2d: %h", i, rcvd_byte);
		end
	end

	// Dump VCD
	initial begin
		$dumpfile("dump.vcd");
		$dumpvars(0, tb);
	end
endmodule