module Data_Decryption(
    output reg [127:0] Dout,      // Decrypted output
    output count_gt_0,            // Counter > 0
    output count_eq_9,            // Counter == 9
    input [127:0] encrypted_text_in, // Encrypted input text
    input [127:0] master_key,     // Master key for round keys 0-10
    input Round10,                // Signal for Round 10
    input Round9,                 // Signal for Round 9
    input init,                   // Initialize registers
    input dec_count,              // Decrement counter
    input en_round_out,          // Enable round output register
    input en_reg_inv_row_out,     // Enable InvShiftRows output register
    input en_reg_inv_sub_out,     // Enable InvSubBytes output register
    input en_reg_inv_col_out,     // Enable InvMixColumns output register
    input en_Dout,                // Enable final output register
    input clock,                  // Clock signal
    input reset                   // Active-low reset
);
    // Internal signals
    wire [127:0] round_in, inv_sub_out, inv_row_out, inv_col_out, mux_out, Din;
    wire [127:0] key_r_out;
    wire [127:0] key_r [0:10];
    
    // Register declarations
    reg [127:0] encrypted_text;
    reg [127:0] round_out;
    reg [127:0] reg_inv_sub_out;
    reg [127:0] reg_inv_row_out;
    reg [127:0] reg_inv_col_out;
    
    // Counter declaration
    reg [3:0] count;

    // Register logic for encrypted_text
    always @(posedge clock or negedge reset) begin
        if (!reset) begin
            encrypted_text <= 0;
        end else if (init) begin
            encrypted_text <= encrypted_text_in;
        end
    end

    // Register logic for round_out
    always @(posedge clock or negedge reset) begin
        if (!reset) begin
            round_out <= 0;
        end else if (en_round_out) begin
            round_out <= round_in;
        end
    end

    // Register logic for reg_inv_sub_out
    always @(posedge clock or negedge reset) begin
        if (!reset) begin
            reg_inv_sub_out <= 0;
        end else if (en_reg_inv_sub_out) begin
            reg_inv_sub_out <= inv_sub_out;
        end
    end

    // Register logic for reg_inv_row_out
    always @(posedge clock or negedge reset) begin
        if (!reset) begin
            reg_inv_row_out <= 0;
        end else if (en_reg_inv_row_out) begin
            reg_inv_row_out <= inv_row_out;
        end
    end

    // Register logic for reg_inv_col_out
    always @(posedge clock or negedge reset) begin
        if (!reset) begin
            reg_inv_col_out <= 0;
        end else if (en_reg_inv_col_out) begin
            reg_inv_col_out <= inv_col_out;
        end
    end

    // Register logic for Dout
    always @(posedge clock or negedge reset) begin
        if (!reset) begin
            Dout <= 0;
        end else if (en_Dout) begin
            Dout <= Din;
        end
    end

    // Counter logic
    always @(posedge clock or negedge reset) begin
        if (!reset) begin
            count <= 0;
        end else if (init) begin
            count <= 4'd10;
        end else if (dec_count) begin
            count <= count - 1;
        end
    end

    // Counter status signals
    assign count_gt_0 = (count > 0);
    assign count_eq_9 = (count == 9);

    // Key expansion from master_key
    Key_extend Key(key_r[0], key_r[1], key_r[2], key_r[3], key_r[4], key_r[5], key_r[6], key_r[7], key_r[8], key_r[9], key_r[10], master_key);

    // Use key_r[count] directly for all rounds, including round 10
    assign key_r_out = key_r[count];

    // Mux for InvShiftRows input
    assign mux_out = Round9 ? round_out : reg_inv_col_out;

    // AES decryption transformations
    inv_Shift_Rows sr0(inv_row_out, mux_out);
    inv_Sub_bytes sb0(inv_sub_out, reg_inv_row_out);
    inv_mix_col mc(inv_col_out, round_out);

    // Round input: Combine mux and AddRoundKey
    assign round_in = (Round10 ? encrypted_text : reg_inv_sub_out) ^ key_r_out;

    // Final output: XOR with round key
    assign Din = reg_inv_sub_out ^ key_r_out;

    // Reset check
    initial begin
        if (!reset) begin
            $display("data_de: Reset triggered, clearing registers");
        end
    end
endmodule