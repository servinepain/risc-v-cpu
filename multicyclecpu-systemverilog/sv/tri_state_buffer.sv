module tri_state_buffer (
    input  logic        output_en,
    input  logic [31:0] buffer_input,
    output wire  [31:0] buffer_output
);
    assign buffer_output = (output_en === 1'b1) ? buffer_input : 'z;
endmodule
