module extension_unit (
    input  logic [31:7] imm_val,
    input  logic [2:0]  imm_sel,
    output logic [31:0] extended_instr
);
    wire [31:0] imm_i = {{20{imm_val[31]}}, imm_val[31:20]};
    wire [31:0] imm_s = {{20{imm_val[31]}}, imm_val[31:25], imm_val[11:7]};
    wire [31:0] imm_b = {{19{imm_val[31]}}, imm_val[31], imm_val[7],
                         imm_val[30:25], imm_val[11:8], 1'b0};
    wire [31:0] imm_u = {imm_val[31:12], 12'b0};
    wire [31:0] imm_j = {{11{imm_val[31]}}, imm_val[31], imm_val[19:12],
                         imm_val[20], imm_val[30:21], 1'b0};

    always_comb begin
        case (imm_sel)
            3'b010: extended_instr = imm_i;
            3'b011: extended_instr = imm_s;
            3'b100: extended_instr = imm_b;
            3'b000: extended_instr = imm_u;
            3'b001: extended_instr = imm_j;
            default: extended_instr = '0;
        endcase
    end
endmodule
