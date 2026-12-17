module mux_3to1 (
    input  logic [31:0] in0, in1, in2,
    output logic [31:0] out_y,
    input  logic [1:0]  sel
);
    always_comb begin
        case (sel)
            2'b00: out_y = in0;
            2'b01: out_y = in1;
            2'b10: out_y = in2;
            default: out_y = '0;
        endcase
    end
endmodule
