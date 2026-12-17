module register_file (
    input  logic        clock,
    input  logic [4:0]  rs1_addr, rs2_addr, rd_addr,
    input  logic [31:0] rd_data,
    output wire  [31:0] rs1_data, rs2_data,
    input  logic        rd_we
);
    logic [31:0] reg_file [0:31];

    initial begin
        for (int i = 0; i < 32; i++) reg_file[i] = '0;
        reg_file[4] = 32'd4;
        reg_file[5] = 32'd5;
        reg_file[6] = 32'hffffffff;
    end

    // Mirror numeric_std.to_integer on a vector with unknown bits.
    function automatic logic [4:0] index_of(input logic [4:0] addr);
        // synthesis translate_off
        if (^addr === 1'bx) index_of = '0;
        else
        // synthesis translate_on
        index_of = addr;
    endfunction

    always @(posedge clock)
        if (rd_we && rd_addr !== 5'd0)
            reg_file[index_of(rd_addr)] <= rd_data;

    assign rs1_data = reg_file[index_of(rs1_addr)];
    assign rs2_data = reg_file[index_of(rs2_addr)];
endmodule
