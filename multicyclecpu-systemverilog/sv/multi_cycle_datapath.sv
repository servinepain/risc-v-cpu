module multi_cycle_datapath (
    input  logic        clock,
    input  logic        adr_src,
    input  logic        pc_write,
    input  logic        ir_write,
    input  logic        mem_write,
    input  logic        reg_write,
    input  logic        output_en,
    input  logic [1:0]  result_src,
    input  logic [2:0]  imm_sel,
    input  logic [1:0]  alu_src_a,
    input  logic [1:0]  alu_src_b,
    input  logic [2:0]  alu_ctrl,
    output wire  [6:0]  op_code,
    output wire  [2:0]  funct3,
    output wire         funct7_bit5,
    output wire         zero_flag,
    output wire  [31:0] dp_out
);
    wire [31:0] pc, pc_old;
    wire [31:0] instruction, imm_ext;
    wire [31:0] rs1_data, rs2_data, read_data;
    wire [31:0] rs1_reg, rs2_reg, alu_reg;
    wire [31:0] alu_result, src_a, src_b;
    wire [31:0] address, result_mux_o;
    wire [31:0] data_reg;

    assign funct7_bit5 = instruction[30];
    assign funct3 = instruction[14:12];
    assign op_code = instruction[6:0];

    pc dp_pc (
        .clock(clock),
        .write_en(pc_write),
        .pc_out(pc),
        .pc_next(result_mux_o)
    );

    mux_2to1 dp_adr_src (
        .in0(pc),
        .in1(result_mux_o),
        .out_y(address),
        .sel(adr_src)
    );

    combined_mem #(.program_select(4)) dp_memory (
        .clock(clock),
        .write_en(mem_write),
        .address(address),
        .write_data(rs2_reg),
        .data(read_data)
    );

    register_32 dp_pc_reg (
        .clock(clock),
        .write_en(ir_write),
        .write_data(pc),
        .data(pc_old)
    );

    register_32 dp_ir (
        .clock(clock),
        .write_en(ir_write),
        .write_data(read_data),
        .data(instruction)
    );

    register_file dp_regfile (
        .clock(clock),
        .rs1_addr(instruction[19:15]),
        .rs2_addr(instruction[24:20]),
        .rd_addr(instruction[11:7]),
        .rd_data(result_mux_o),
        .rs1_data(rs1_data),
        .rs2_data(rs2_data),
        .rd_we(reg_write)
    );

    extension_unit dp_imm_ext (
        .imm_val(instruction[31:7]),
        .imm_sel(imm_sel),
        .extended_instr(imm_ext)
    );

    register_32 dp_acc_a (
        .clock(clock),
        .write_en(1'b1),
        .write_data(rs1_data),
        .data(rs1_reg)
    );

    register_32 dp_acc_b (
        .clock(clock),
        .write_en(1'b1),
        .write_data(rs2_data),
        .data(rs2_reg)
    );

    mux_3to1 dp_a_src (
        .in0(pc_old),
        .in1(pc),
        .in2(rs1_reg),
        .out_y(src_a),
        .sel(alu_src_a)
    );

    mux_3to1 dp_b_src (
        .in0(rs2_reg),
        .in1(imm_ext),
        .in2(32'd4),
        .out_y(src_b),
        .sel(alu_src_b)
    );

    alu dp_alu (
        .src_a(src_a),
        .src_b(src_b),
        .alu_ctrl(alu_ctrl),
        .result(alu_result),
        .zero_flag(zero_flag)
    );

    register_32 dp_alu_reg (
        .clock(clock),
        .write_en(1'b1),
        .write_data(alu_result),
        .data(alu_reg)
    );

    register_32 dp_data_reg (
        .clock(clock),
        .write_en(1'b1),
        .write_data(read_data),
        .data(data_reg)
    );

    mux_3to1 dp_result_src (
        .in0(alu_reg),
        .in1(alu_result),
        .in2(data_reg),
        .out_y(result_mux_o),
        .sel(result_src)
    );

    tri_state_buffer dp_output_buffer (
        .output_en(output_en),
        .buffer_input(result_mux_o),
        .buffer_output(dp_out)
    );
endmodule
