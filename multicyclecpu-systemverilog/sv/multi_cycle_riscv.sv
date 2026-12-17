module multi_cycle_riscv (
    input  logic        clock,
    input  logic        reset,
    output wire  [31:0] result
);
    wire        zero_flag;
    wire        adr_src;
    wire        pc_write;
    wire        ir_write;
    wire        mem_write;
    wire        reg_write;
    wire        funct7_bit5;
    wire        output_en;
    wire [1:0]  result_src;
    wire [1:0]  alu_src_a;
    wire [1:0]  alu_src_b;
    wire [2:0]  funct3;
    wire [2:0]  imm_sel;
    wire [2:0]  alu_ctrl;
    wire [6:0]  op_code;

    multi_cycle_datapath datapath (
        .clock(clock),
        .adr_src(adr_src),
        .pc_write(pc_write),
        .ir_write(ir_write),
        .mem_write(mem_write),
        .reg_write(reg_write),
        .output_en(output_en),
        .result_src(result_src),
        .imm_sel(imm_sel),
        .alu_src_a(alu_src_a),
        .alu_src_b(alu_src_b),
        .alu_ctrl(alu_ctrl),
        .op_code(op_code),
        .funct3(funct3),
        .funct7_bit5(funct7_bit5),
        .zero_flag(zero_flag),
        .dp_out(result)
    );

    multi_cycle_controller control_unit (
        .clock(clock),
        .reset(reset),
        .op_code(op_code),
        .funct3(funct3),
        .funct7_bit5(funct7_bit5),
        .zero_flag(zero_flag),
        .output_en(output_en),
        .adr_src(adr_src),
        .pc_write(pc_write),
        .ir_write(ir_write),
        .mem_write(mem_write),
        .reg_write(reg_write),
        .result_src(result_src),
        .imm_sel(imm_sel),
        .alu_src_a(alu_src_a),
        .alu_src_b(alu_src_b),
        .alu_ctrl(alu_ctrl)
    );
endmodule
