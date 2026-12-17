`timescale 1ns/1ps
module determinant_tb;
    logic clock = 0;
    logic reset = 1;
    wire [31:0] result;
    multi_cycle_riscv dut (.clock(clock), .reset(reset), .result(result));

    initial begin
        #1 reset = 0;
        #1;
        for (int cycle = 1; cycle <= 101; cycle++) begin
            clock = 1;
            #1;
            // The VHDL run first reaches HALT on rising edge 65 (258 ns).
            if (cycle < 65) begin
                if (dut.control_unit.current_state === 4'd9)
                    $fatal(1, "Early HALT at edge %0d", cycle);
            end else begin
                if (dut.control_unit.current_state !== 4'd9 ||
                    dut.datapath.pc !== 32'd76 ||
                    {dut.pc_write,dut.ir_write,dut.mem_write,dut.reg_write} !== 4'b0 ||
                    dut.datapath.dp_regfile.reg_file[15] !== 32'd5 ||
                    dut.datapath.dp_regfile.reg_file[16] !== 32'd1)
                    $fatal(1, "Unexpected determinant or HALT behavior at edge %0d", cycle);
            end
            #1 clock = 0;
            #2;
        end
        $display("PASS determinant: x15=5, x16=1, HALT edges 65 through 101");
        $finish;
    end
endmodule
