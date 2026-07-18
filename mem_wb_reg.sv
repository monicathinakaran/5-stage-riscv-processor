`include "processor_defines.sv"

module mem_wb_reg(
    input logic clk,
    input logic rst_n,
    
    input logic mem_reg_write,
    input logic [2:0] mem_load_control,
    
    input logic [31:0] mem_alu_result,
    input logic [31:0] mem_read_data,
    input logic [4:0] mem_rd_addr,

    output logic wb_reg_write,
    output logic [2:0] wb_load_control,

    output logic [31:0] wb_alu_result,
    output logic [31:0] wb_read_data,
    output logic [4:0] wb_rd_addr
);

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wb_reg_write    <= 1'b0;
            wb_load_control <= `LD_NOP;
            wb_alu_result   <= 32'h0;
            wb_read_data    <= 32'h0;
            wb_rd_addr      <= 5'h0;
        end
        else begin
            wb_reg_write    <= mem_reg_write;
            wb_load_control <= mem_load_control;
            wb_alu_result   <= mem_alu_result;
            wb_read_data    <= mem_read_data;
            wb_rd_addr      <= mem_rd_addr;
        end
    end
endmodule
