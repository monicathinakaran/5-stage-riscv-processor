`include "processor_defines.sv"

module id_ex_reg(
    input logic clk,
    input logic rst_n,
    input logic flush,
    
    input logic [4:0] id_alu_control,
    input logic [2:0] id_load_control,
    input logic [2:0] id_store_control,
    input logic [2:0] id_branch_control,
    input logic [1:0] id_jump_control,
    input logic id_reg_write,
    
    input logic [31:0] id_pc,
    input logic [31:0] id_rs1_val,
    input logic [31:0] id_rs2_val,
    input logic [31:0] id_imm,
    input logic [4:0] id_rs1_addr,
    input logic [4:0] id_rs2_addr,
    input logic [4:0] id_rd_addr,

    output logic [4:0] ex_alu_control,
    output logic [2:0] ex_load_control,
    output logic [2:0] ex_store_control,
    output logic [2:0] ex_branch_control,
    output logic [1:0] ex_jump_control,
    output logic ex_reg_write,

    output logic [31:0] ex_pc,
    output logic [31:0] ex_rs1_val,
    output logic [31:0] ex_rs2_val,
    output logic [31:0] ex_imm,
    output logic [4:0] ex_rs1_addr,
    output logic [4:0] ex_rs2_addr,
    output logic [4:0] ex_rd_addr
);

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n || flush) begin
            ex_alu_control    <= `ALU_NOP;
            ex_load_control   <= `LD_NOP;
            ex_store_control  <= `STR_NOP;
            ex_branch_control <= `BR_NOP;
            ex_jump_control   <= `JMP_NOP;
            ex_reg_write      <= 1'b0;
            ex_pc             <= 32'h0;
            ex_rs1_val        <= 32'h0;
            ex_rs2_val        <= 32'h0;
            ex_imm            <= 32'h0;
            ex_rs1_addr       <= 5'h0;
            ex_rs2_addr       <= 5'h0;
            ex_rd_addr        <= 5'h0;
        end
        else begin
            ex_alu_control    <= id_alu_control;
            ex_load_control   <= id_load_control;
            ex_store_control  <= id_store_control;
            ex_branch_control <= id_branch_control;
            ex_jump_control   <= id_jump_control;
            ex_reg_write      <= id_reg_write;
            ex_pc             <= id_pc;
            ex_rs1_val        <= id_rs1_val;
            ex_rs2_val        <= id_rs2_val;
            ex_imm            <= id_imm;
            ex_rs1_addr       <= id_rs1_addr;
            ex_rs2_addr       <= id_rs2_addr;
            ex_rd_addr        <= id_rd_addr;
        end
    end
endmodule
