module pc (
    input  logic        clock, write_en,
    input  logic [31:0] pc_next,
    output wire  [31:0] pc_out
);
    logic [31:0] pc_reg = '0;
    assign pc_out = pc_reg;

    always_ff @(posedge clock)
        if (write_en) pc_reg <= pc_next;
endmodule
