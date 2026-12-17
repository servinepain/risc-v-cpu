module multi_cycle_controller (
    input  logic       clock, reset,
    input  logic [6:0] op_code,
    input  logic [2:0] funct3,
    input  logic       funct7_bit5, zero_flag,
    output wire        output_en,
    output logic       adr_src, pc_write, ir_write, mem_write, reg_write,
    output logic [1:0] result_src,
    output logic [2:0] imm_sel,
    output logic [1:0] alu_src_a, alu_src_b,
    output logic [2:0] alu_ctrl
);
    typedef enum logic [3:0] {
        RESET_INIT, FETCH, DECODE, MEM_ADR, MEM_READ,
        MEM_WB, ALU_WB, MEM_W, BRANCH, HALT
    } state_type;
    state_type current_state = RESET_INIT;
    state_type next_state;

    localparam logic [6:0] OPCODE_LW   = 7'b0000011,
                           OPCODE_SW   = 7'b0100011,
                           OPCODE_ADD  = 7'b0110011,
                           OPCODE_BEQ  = 7'b1100011,
                           OPCODE_ADDI = 7'b0010011,
                           OPCODE_HALT = 7'b0001011,
                           OPCODE_SUB  = 7'b1011011,
                           OPCODE_BNE  = 7'b0101011;

    // Visible for debugging only. All instruction decisions use op_code.
    wire [10:0] aux = {funct7_bit5, funct3, op_code};
    assign output_en = 1'b1;

    always_comb begin
        case (op_code)
            OPCODE_LW, OPCODE_ADDI: imm_sel = 3'b010;
            OPCODE_SW:              imm_sel = 3'b011;
            OPCODE_BEQ, OPCODE_BNE: imm_sel = 3'b100;
            default:                imm_sel = 3'b111;
        endcase
    end

    always_ff @(posedge clock or posedge reset) begin
        if (reset) current_state <= RESET_INIT;
        else       current_state <= next_state;
    end

    always_comb begin
        pc_write = 1'b0;
        ir_write = 1'b0;
        mem_write = 1'b0;
        reg_write = 1'b0;
        adr_src = 1'b0;
        alu_src_a = 2'b01;
        alu_src_b = 2'b10;
        result_src = 2'b01;
        alu_ctrl = 3'b100;
        next_state = current_state;

        case (current_state)
            RESET_INIT: begin
                next_state = FETCH;
                ir_write = 1'b1;
                pc_write = 1'b1;
            end
            FETCH: next_state = DECODE;
            HALT: next_state = HALT;
            DECODE: begin
                case (op_code)
                    OPCODE_LW, OPCODE_SW: begin
                        next_state = MEM_ADR;
                        alu_src_a = 2'b10;
                        alu_src_b = 2'b01;
                        result_src = 2'b00;
                    end
                    OPCODE_SUB, OPCODE_ADD, OPCODE_ADDI: begin
                        next_state = ALU_WB;
                        alu_ctrl = (op_code == OPCODE_SUB) ? 3'b101 : 3'b100;
                        alu_src_a = 2'b10;
                        alu_src_b = (op_code == OPCODE_ADDI) ? 2'b01 : 2'b00;
                        reg_write = 1'b1;
                    end
                    OPCODE_BNE, OPCODE_BEQ: begin
                        alu_ctrl = 3'b101;
                        alu_src_a = 2'b10;
                        alu_src_b = 2'b00;
                        if ((zero_flag === 1'b1) == (op_code == OPCODE_BEQ))
                            next_state = BRANCH;
                        else
                            next_state = ALU_WB;
                    end
                    OPCODE_HALT: next_state = HALT;
                    default: ; // Unknown opcodes hold DECODE.
                endcase
            end
            MEM_ADR: begin
                result_src = 2'b00;
                adr_src = 1'b1;
                case (op_code)
                    OPCODE_LW: next_state = MEM_READ;
                    OPCODE_SW: begin
                        next_state = MEM_W;
                        mem_write = 1'b1;
                    end
                    default: next_state = FETCH;
                endcase
            end
            MEM_READ: begin
                next_state = MEM_WB;
                result_src = 2'b10;
                reg_write = 1'b1;
            end
            MEM_WB, ALU_WB, MEM_W: begin
                next_state = FETCH;
                ir_write = 1'b1;
                pc_write = 1'b1;
            end
            BRANCH: begin
                next_state = ALU_WB;
                alu_src_a = 2'b00;
                alu_src_b = 2'b01;
                pc_write = 1'b1;
            end
            default: next_state = FETCH;
        endcase
    end
endmodule
