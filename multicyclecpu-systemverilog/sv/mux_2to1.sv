// Address mux from lab3_part1_resources/mux_2to1.vhdl
module mux_2to1 (
    input  logic [31:0] in0,
    input  logic [31:0] in1,
    output wire  [31:0] out_y,
    input  logic        sel
);
    // VHDL selects in1 for every selector other than an exact zero.
    assign out_y = (sel === 1'b0) ? in0 : in1;
endmodule
