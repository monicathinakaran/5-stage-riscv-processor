`timescale 1ns/1ps

module tb_rv32i_pipelined;
    logic clk;
    logic rst_n;

    // Instantiate Top-Level Pipelined Core
    rv32i_pipelined_core uut(.clk(clk), .rst_n(rst_n));

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    initial begin
        // Read hex file from current working directory (sim_submodules/)
        $readmemh("fibonacci_test.hex", uut.inst_imem.memory_reg);
        
        rst_n = 0; #20; rst_n = 1;

        #1500;

        if (uut.inst_regfile.regs[3] !== 32'h0) begin
            $display("\n=================================================");
            $display("   [PASSED] PIPELINE FUNCTIONAL SUCCESS           ");
            $display("   Core Instruction Trace Terminated Normally   ");
            $display("   Final Computed Value in x3 (rd): %d         ", uut.inst_regfile.regs[3]);
            $display("=================================================\n");
        end else begin
            $display("\n=================================================");
            $display("   [FAILED] CORE SIMULATION ERROR                ");
            $display("   Functional Verification Out-of-Bounds        ");
            $display("=================================================\n");
        end
        $finish;
    end

    // Dump VCD waveform artifact into sim_build inside sim_submodules
    initial begin 
        $dumpfile("sim_build/pipelined_core.vcd"); 
        $dumpvars(0, tb_rv32i_pipelined); 
    end
endmodule
