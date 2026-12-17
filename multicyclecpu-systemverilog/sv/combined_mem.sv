module combined_mem #(
    parameter integer program_select = 0
) (
    input  logic        clock, write_en,
    input  logic [31:0] address, write_data,
    output wire  [31:0] data
);
    logic [7:0] RAM [0:1023];
    wire [9:0] addr_int =
        // synthesis translate_off
        (^address[9:0] === 1'bx) ? 10'd0 :
        // synthesis translate_on
        address[9:0];

    // Byte images from combined_memory.vhdl, least significant byte first.
    initial begin
        for (int i = 0; i < 1024; i++) RAM[i] = 8'h00;
        case (program_select)
            1: begin // PROGRAM_1
                RAM[0] = 8'h93; RAM[1] = 8'h02; RAM[2] = 8'h70; RAM[3] = 8'h00; // ADDI x5, x0, 7
                RAM[4] = 8'h13; RAM[5] = 8'h03; RAM[6] = 8'h30; RAM[7] = 8'h00; // ADDI x6, x0, 3
                RAM[8] = 8'h93; RAM[9] = 8'h83; RAM[10] = 8'h52; RAM[11] = 8'h00; // ADDI x7, x5, 5
                RAM[12] = 8'h13; RAM[13] = 8'h04; RAM[14] = 8'hA0; RAM[15] = 8'h00; // ADDI x8, x0, 10
                RAM[16] = 8'h93; RAM[17] = 8'h04; RAM[18] = 8'hD4; RAM[19] = 8'hFF; // ADDI x9, x8, -3
                RAM[20] = 8'h0B; RAM[21] = 8'h00; RAM[22] = 8'h00; RAM[23] = 8'h00;
            end
            2: begin // PROGRAM_2
                RAM[0] = 8'h93; RAM[1] = 8'h02; RAM[2] = 8'h70; RAM[3] = 8'h00; // ADDI x5, x0, 7
                RAM[4] = 8'h13; RAM[5] = 8'h03; RAM[6] = 8'h30; RAM[7] = 8'h00; // ADDI x6, x0, 3
                RAM[8] = 8'h2B; RAM[9] = 8'h94; RAM[10] = 8'h62; RAM[11] = 8'h00; // BNE x5, x6, +8
                RAM[12] = 8'h93; RAM[13] = 8'h03; RAM[14] = 8'h30; RAM[15] = 8'h06; // ADDI x7, x0, 99 (skipped)
                RAM[16] = 8'h93; RAM[17] = 8'h03; RAM[18] = 8'hA0; RAM[19] = 8'h02; // ADDI x7, x0, 42
                RAM[20] = 8'h2B; RAM[21] = 8'h94; RAM[22] = 8'h52; RAM[23] = 8'h00; // BNE x5, x5, +8
                RAM[24] = 8'h13; RAM[25] = 8'h04; RAM[26] = 8'hB0; RAM[27] = 8'h00; // ADDI x8, x0, 11
                RAM[28] = 8'h2B; RAM[29] = 8'h04; RAM[30] = 8'h53; RAM[31] = 8'h00; // BNE x6, x5, +8
                RAM[32] = 8'h93; RAM[33] = 8'h04; RAM[34] = 8'h30; RAM[35] = 8'h06; // ADDI x9, x0, 99 (skipped)
                RAM[36] = 8'h93; RAM[37] = 8'h04; RAM[38] = 8'h90; RAM[39] = 8'h00; // ADDI x9, x0, 9
                RAM[40] = 8'h2B; RAM[41] = 8'h04; RAM[42] = 8'h63; RAM[43] = 8'h00; // BNE x6, x6, +8
                RAM[44] = 8'h13; RAM[45] = 8'h05; RAM[46] = 8'hA0; RAM[47] = 8'h00; // ADDI x10, x0, 10
                RAM[48] = 8'h0B; RAM[49] = 8'h00; RAM[50] = 8'h00; RAM[51] = 8'h00;
            end
            3: begin // PROGRAM_3
                RAM[0] = 8'h93; RAM[1] = 8'h02; RAM[2] = 8'h70; RAM[3] = 8'h00; // ADDI x5, x0, 7
                RAM[4] = 8'h13; RAM[5] = 8'h03; RAM[6] = 8'h30; RAM[7] = 8'h00; // ADDI x6, x0, 3
                RAM[8] = 8'hB3; RAM[9] = 8'h83; RAM[10] = 8'h62; RAM[11] = 8'h00; // ADD x7, x5, x6 = 10
                RAM[12] = 8'h5B; RAM[13] = 8'h84; RAM[14] = 8'h62; RAM[15] = 8'h40; // SUB x8, x5, x6 = 4
                RAM[16] = 8'h23; RAM[17] = 8'h20; RAM[18] = 8'h70; RAM[19] = 8'h10; // SW x7, 256(x0)
                RAM[20] = 8'h83; RAM[21] = 8'h24; RAM[22] = 8'h00; RAM[23] = 8'h10; // LW x9, 256(x0)
                RAM[24] = 8'h2B; RAM[25] = 8'h94; RAM[26] = 8'h62; RAM[27] = 8'h00; // BNE x5, x6, +8
                RAM[28] = 8'h13; RAM[29] = 8'h05; RAM[30] = 8'h30; RAM[31] = 8'h06; // ADDI x10, x0, 99 (skipped)
                RAM[32] = 8'h13; RAM[33] = 8'h05; RAM[34] = 8'hA0; RAM[35] = 8'h02; // ADDI x10, x0, 42
                RAM[36] = 8'h2B; RAM[37] = 8'h94; RAM[38] = 8'h52; RAM[39] = 8'h00; // BNE x5, x5, +8
                RAM[40] = 8'h93; RAM[41] = 8'h05; RAM[42] = 8'hB0; RAM[43] = 8'h00; // ADDI x11, x0, 11
                RAM[44] = 8'h63; RAM[45] = 8'h84; RAM[46] = 8'h62; RAM[47] = 8'h00; // BEQ x5, x6, +8
                RAM[48] = 8'h93; RAM[49] = 8'h06; RAM[50] = 8'hD0; RAM[51] = 8'h00; // ADDI x13, x0, 13
                RAM[52] = 8'h63; RAM[53] = 8'h84; RAM[54] = 8'h52; RAM[55] = 8'h00; // BEQ x5, x5, +8
                RAM[56] = 8'h13; RAM[57] = 8'h06; RAM[58] = 8'h30; RAM[59] = 8'h06; // ADDI x12, x0, 99 (skipped)
                RAM[60] = 8'h13; RAM[61] = 8'h06; RAM[62] = 8'hC0; RAM[63] = 8'h00; // ADDI x12, x0, 12
                RAM[64] = 8'h0B; RAM[65] = 8'h00; RAM[66] = 8'h00; RAM[67] = 8'h00; // HALT
            end
            4: begin // PROGRAM_4
                RAM[0] = 8'h93; RAM[1] = 8'h02; RAM[2] = 8'h20; RAM[3] = 8'h00; // ADDI x5, x0, 2
                RAM[4] = 8'h13; RAM[5] = 8'h03; RAM[6] = 8'h40; RAM[7] = 8'h00; // ADDI x6, x0, 4
                RAM[8] = 8'h93; RAM[9] = 8'h03; RAM[10] = 8'h30; RAM[11] = 8'h00; // ADDI x7, x0, 3
                RAM[12] = 8'h13; RAM[13] = 8'h04; RAM[14] = 8'h10; RAM[15] = 8'h00; // ADDI x8, x0, 1
                RAM[16] = 8'h13; RAM[17] = 8'h05; RAM[18] = 8'h00; RAM[19] = 8'h00; // ADDI x10, x0, 0
                RAM[20] = 8'h93; RAM[21] = 8'h85; RAM[22] = 8'h02; RAM[23] = 8'h00; // ADDI x11, x5, 0
                RAM[24] = 8'h33; RAM[25] = 8'h05; RAM[26] = 8'h65; RAM[27] = 8'h00; // ADD x10, x10, x6
                RAM[28] = 8'h93; RAM[29] = 8'h85; RAM[30] = 8'hF5; RAM[31] = 8'hFF; // ADDI x11, x11, -1
                RAM[32] = 8'hAB; RAM[33] = 8'h9C; RAM[34] = 8'h05; RAM[35] = 8'hFE; // BNE x11, x0, -8
                RAM[36] = 8'h93; RAM[37] = 8'h06; RAM[38] = 8'h00; RAM[39] = 8'h00; // ADDI x13, x0, 0
                RAM[40] = 8'h13; RAM[41] = 8'h07; RAM[42] = 8'h04; RAM[43] = 8'h00; // ADDI x14, x8, 0
                RAM[44] = 8'hB3; RAM[45] = 8'h86; RAM[46] = 8'h76; RAM[47] = 8'h00; // ADD x13, x13, x7
                RAM[48] = 8'h13; RAM[49] = 8'h07; RAM[50] = 8'hF7; RAM[51] = 8'hFF; // ADDI x14, x14, -1
                RAM[52] = 8'hAB; RAM[53] = 8'h1C; RAM[54] = 8'h07; RAM[55] = 8'hFE; // BNE x14, x0, -8
                RAM[56] = 8'hDB; RAM[57] = 8'h07; RAM[58] = 8'hD5; RAM[59] = 8'h40; // SUB x15, x10, x13
                RAM[60] = 8'h13; RAM[61] = 8'h08; RAM[62] = 8'h10; RAM[63] = 8'h00; // ADDI x16, x0, 1
                RAM[64] = 8'h2B; RAM[65] = 8'h94; RAM[66] = 8'h07; RAM[67] = 8'h00; // BNE x15, x0, +8
                RAM[68] = 8'h13; RAM[69] = 8'h08; RAM[70] = 8'h00; RAM[71] = 8'h00; // ADDI x16, x0, 0
                RAM[72] = 8'h0B; RAM[73] = 8'h00; RAM[74] = 8'h00; RAM[75] = 8'h00; // HALT-
            end
            default: begin // PROGRAM_0
                RAM[0] = 8'h93; RAM[1] = 8'h02; RAM[2] = 8'h70; RAM[3] = 8'h00; // ADDI x5, x0, 7
                RAM[4] = 8'h13; RAM[5] = 8'h03; RAM[6] = 8'h30; RAM[7] = 8'h00; // ADDI x6, x0, 3
                RAM[8] = 8'hDB; RAM[9] = 8'h83; RAM[10] = 8'h62; RAM[11] = 8'h40; // SUB x7, x5, x6 = 4
                RAM[12] = 8'h5B; RAM[13] = 8'h04; RAM[14] = 8'h53; RAM[15] = 8'h40; // SUB x8, x6, x5 = -4
                RAM[16] = 8'hDB; RAM[17] = 8'h84; RAM[18] = 8'h52; RAM[19] = 8'h40; // SUB x9, x5, x5 = 0
                RAM[20] = 8'h5B; RAM[21] = 8'h05; RAM[22] = 8'h50; RAM[23] = 8'h40; // SUB x10, x0, x5 = -7
                RAM[24] = 8'h0B; RAM[25] = 8'h00; RAM[26] = 8'h00; RAM[27] = 8'h00;
            end
        endcase
    end

    always @(posedge clock) begin
        if (write_en) begin
            RAM[addr_int]     <= write_data[7:0];
            RAM[addr_int + 1] <= write_data[15:8];
            RAM[addr_int + 2] <= write_data[23:16];
            RAM[addr_int + 3] <= write_data[31:24];
        end
    end

    assign data = {RAM[addr_int + 3], RAM[addr_int + 2],
                   RAM[addr_int + 1], RAM[addr_int]};
endmodule
