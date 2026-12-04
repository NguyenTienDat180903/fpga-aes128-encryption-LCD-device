module AES_Decryption(
    output done,                  // Decryption complete signal
    output [127:0] Dout,         // Decrypted output
    input [127:0] encrypted_text_in, // Encrypted input text
    input [127:0] master_key,    // Master key for round keys 0-10
    input decrypt,               // Start decryption signal
    input clock,                 // Clock signal
    input reset                  // Active-low reset
);
    wire Round10, Round9, init, dec_count, en_round_out, en_reg_inv_row_out, 
         en_reg_inv_sub_out, en_reg_inv_col_out, en_Dout, count_gt_0, count_eq_9;

    // Control unit
    Control_Decryption cu_dec(
        .done(done),
        .Round10(Round10),
        .Round9(Round9),
        .init(init),
        .dec_count(dec_count),
        .en_round_out(en_round_out),
        .en_reg_inv_row_out(en_reg_inv_row_out),
        .en_reg_inv_sub_out(en_reg_inv_sub_out),
        .en_reg_inv_col_out(en_reg_inv_col_out),
        .en_Dout(en_Dout),
        .decrypt(decrypt),
        .count_gt_0(count_gt_0),
        .count_eq_9(count_eq_9),
        .clock(clock),
        .reset(reset)
    );

    // Data path
    Data_Decryption dp_dec(
        .Dout(Dout),
        .count_gt_0(count_gt_0),
        .count_eq_9(count_eq_9),
        .encrypted_text_in(encrypted_text_in),
        .master_key(master_key), // Master key provides all round keys
        .Round10(Round10),
        .Round9(Round9),
        .init(init),
        .dec_count(dec_count),
        .en_round_out(en_round_out),
        .en_reg_inv_row_out(en_reg_inv_row_out),
        .en_reg_inv_sub_out(en_reg_inv_sub_out),
        .en_reg_inv_col_out(en_reg_inv_col_out),
        .en_Dout(en_Dout),
        .clock(clock),
        .reset(reset)
    );
endmodule