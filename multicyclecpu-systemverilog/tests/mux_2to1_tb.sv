module mux_2to1_tb;
    logic [31:0] in0, in1, expected;
    wire  [31:0] out_y;
    logic sel;
    integer fd, count;

    mux_2to1 dut (.in0(in0), .in1(in1), .out_y(out_y), .sel(sel));

    initial begin
        fd = $fopen("vectors.txt", "r");
        if (!fd) $fatal(1, "Missing GHDL vectors");
        count = 0;
        while ($fscanf(fd, "%b %b %b %b", in0, in1, sel, expected) == 4) begin
            #1;
            if (out_y !== expected)
                $fatal(1, "in0=%b in1=%b sel=%b got=%b expected=%b",
                       in0, in1, sel, out_y, expected);
            count++;
        end
        $fclose(fd);
        if (count != 152) $fatal(1, "Unexpected vector count %0d", count);
        $display("PASS: %0d vectors matched VHDL", count);
    end
endmodule
