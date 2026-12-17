module alu (
    input  logic [31:0] src_a, src_b,
    input  logic [2:0]  alu_ctrl,
    output wire  [31:0] result,
    output wire         zero_flag, negative_flag, borrow_flag
);
    logic [31:0] alu_out;
    wire [32:0] src_sub_u = {1'b0, src_a} - {1'b0, src_b};

    assign result = alu_out;
    assign zero_flag = (alu_out === 32'b0);
    assign negative_flag = (alu_out[31] === 1'b1);
    // Independent of the selected operation in the original ALU.
    assign borrow_flag = (src_sub_u[32] === 1'b1);

    always_comb begin
        case (alu_ctrl)
            3'b001: alu_out = src_a & src_b;
            3'b010: alu_out = src_a | src_b;
            3'b011: alu_out = src_a ^ src_b;
            3'b100: alu_out = src_a + src_b;
            3'b101: alu_out = src_a - src_b;
            3'b110: alu_out = $signed(src_a) - $signed(src_b);
            3'b111: alu_out = src_sub_u[31:0];
            default: alu_out = '0;
        endcase
    end
endmodule
