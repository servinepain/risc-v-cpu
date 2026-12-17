module register_32 (
    input  logic        clock, write_en,
    input  logic [31:0] write_data,
    output logic [31:0] data
);
    always_ff @(posedge clock)
        if (write_en) data <= write_data;
endmodule
