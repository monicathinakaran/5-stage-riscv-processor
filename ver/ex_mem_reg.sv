`include "processor_defines.sv"

module ex_mem_reg(
    input logic clk,
    input logic rst_n,
    
    input logic [2:0] ex_load_control,
    input logic [2:0] ex_store_control,
    input logic ex_reg_write,
    
    input logic [31:0] ex_alu_result,
    input logic [31:0] ex_rs2_val_forwarded,
    input logic [4:0] ex_rd_addr,

    output logic [2:0] mem_load_control,
    output logic [2:0] mem_store_control,
    output logic mem_reg_write,

    output logic [31:0] mem_alu_result,
    output logic [31:0] mem_store_data,
    output logic [4:0] mem_rd_addr
);

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            mem_load_control  <= `LD_NOP;
            mem_store_control <= `STR_NOP;
            mem_reg_write     <= 1'b0;
            mem_alu_result    <= 32'h0;
            mem_store_data    <= 32'h0;
            mem_rd_addr       <= 5'h0;
        end
        else begin
            mem_load_control  <= ex_load_control;
            mem_store_control <= ex_store_control;
            mem_reg_write     <= ex_reg_write;
            mem_alu_result    <= ex_alu_result;
            mem_store_data    <= ex_rs2_val_forwarded;
            mem_rd_addr       <= ex_rd_addr;
        end
    end
endmodule
