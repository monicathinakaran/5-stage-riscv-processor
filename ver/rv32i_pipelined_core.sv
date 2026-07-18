`include "processor_defines.sv"

module rv32i_pipelined_core(
    input logic clk,
    input logic rst_n
);
    // [IF Stage]
    logic [31:0] if_pc, if_pc_prev, if_inst;
    logic stall_pc, pc_update_control;
    logic [31:0] pc_update_val;
    ifu inst_ifu(.i_clk(clk), .i_rst(rst_n), .stall_pc(stall_pc), .pc_update_control(pc_update_control), .pc_update_val(pc_update_val), .pc(if_pc), .pc_prev(if_pc_prev));
    mem inst_imem(.i_clk(clk), .i_rst(rst_n), .in_mem_addr(if_pc[`MEM_ADDR_WD+1:2]), .in_mem_re_web(1'b1), .in_mem_write_data(32'h0), .in_mem_byte_en(4'h0), .out_mem_data(if_inst));

    // [IF/ID Reg]
    logic [31:0] id_pc, id_inst;
    logic stall_if_id, flush_if_id;
    if_id_reg inst_if_id(.clk(clk), .rst_n(rst_n), .stall(stall_if_id), .flush(flush_if_id), .if_pc(if_pc), .if_inst(if_inst), .id_pc(id_pc), .id_inst(id_inst));

    // [ID Stage]
    logic [4:0] id_rs1_addr, id_rs2_addr, id_rd_addr;
    logic [31:0] id_imm, id_rs1_val, id_rs2_val;
    logic [4:0] id_alu_control;
    logic [2:0] id_load_control, id_store_control, id_branch_control;
    logic [1:0] id_jump_control;
    logic id_reg_write;
    idu inst_idu(.instruction_code(id_inst), .rs1(id_rs1_addr), .rs2(id_rs2_addr), .rd(id_rd_addr), .imm(id_imm), .alu_control(id_alu_control), .load_control(id_load_control), .store_control(id_store_control), .branch_control(id_branch_control), .jump_control(id_jump_control));
    assign id_reg_write = (id_alu_control != `ALU_NOP) || (id_load_control != `LD_NOP) || (id_jump_control != `JMP_NOP) || (id_inst[6:0] == `OP_LUI) || (id_inst[6:0] == `OP_AUIPC);
    logic wb_reg_write;
    logic [4:0] wb_rd_addr;
    logic [31:0] wb_final_data;
    regfile inst_regfile(.i_clk(clk), .i_rst(rst_n), .rs1(id_rs1_addr), .rs2(id_rs2_addr), .rd(wb_rd_addr), .rd_write_control(wb_reg_write), .rd_write_val(wb_final_data), .rs1_val(id_rs1_val), .rs2_val(id_rs2_val));

    // [ID/EX Reg]
    logic flush_id_ex, ex_reg_write;
    logic [4:0] ex_alu_control, ex_rs1_addr, ex_rs2_addr, ex_rd_addr;
    logic [2:0] ex_load_control, ex_store_control, ex_branch_control;
    logic [1:0] ex_jump_control;
    logic [31:0] ex_pc, ex_rs1_val, ex_rs2_val, ex_imm;
    id_ex_reg inst_id_ex(.clk(clk), .rst_n(rst_n), .flush(flush_id_ex), .id_alu_control(id_alu_control), .id_load_control(id_load_control), .id_store_control(id_store_control), .id_branch_control(id_branch_control), .id_jump_control(id_jump_control), .id_reg_write(id_reg_write), .id_pc(id_pc), .id_rs1_val(id_rs1_val), .id_rs2_val(id_rs2_val), .id_imm(id_imm), .id_rs1_addr(id_rs1_addr), .id_rs2_addr(id_rs2_addr), .id_rd_addr(id_rd_addr), .ex_alu_control(ex_alu_control), .ex_load_control(ex_load_control), .ex_store_control(ex_store_control), .ex_branch_control(ex_branch_control), .ex_jump_control(ex_jump_control), .ex_reg_write(ex_reg_write), .ex_pc(ex_pc), .ex_rs1_val(ex_rs1_val), .ex_rs2_val(ex_rs2_val), .ex_imm(ex_imm), .ex_rs1_addr(ex_rs1_addr), .ex_rs2_addr(ex_rs2_addr), .ex_rd_addr(ex_rd_addr));

    // [EX Stage]
    logic [1:0] forward_a, forward_b;
    logic [31:0] ex_operand_a, ex_operand_b, mem_alu_result;
    always_comb begin
        case(forward_a)
            2'b10:   ex_operand_a = mem_alu_result;
            2'b01:   ex_operand_a = wb_final_data;
            default: ex_operand_a = ex_rs1_val;
        endcase
        case(forward_b)
            2'b10:   ex_operand_b = mem_alu_result;
            2'b01:   ex_operand_b = wb_final_data;
            default: ex_operand_b = ex_rs2_val;
        endcase
    end
    logic [31:0] alu_result, ex_result_data;
    logic alu_rw_ctrl, branch_pc_ctrl, branch_ignore, jump_rw_ctrl, jump_pc_ctrl, jump_ignore;
    logic [31:0] branch_pc_target, jump_rw_val, jump_pc_target;
    alu inst_alu(.pc_prev(ex_pc), .imm(ex_imm), .rs1_val(ex_operand_a), .rs2_val(ex_operand_b), .alu_control(ex_alu_control), .rd_write_control(alu_rw_ctrl), .rd_write_val(alu_result));
    branch inst_branch(.i_clk(clk), .i_rst(rst_n), .pc_prev(ex_pc), .imm(ex_imm), .rs1_val(ex_operand_a), .rs2_val(ex_operand_b), .branch_control(ex_branch_control), .pc_update_control(branch_pc_ctrl), .pc_update_val(branch_pc_target), .ignore_curr_inst(branch_ignore));
    jump inst_jump(.i_clk(clk), .i_rst(rst_n), .pc_prev(ex_pc), .imm(ex_imm), .rs1_val(ex_operand_a), .jump_control(ex_jump_control), .rd_write_control(jump_rw_ctrl), .rd_write_val(jump_rw_val), .pc_update_control(jump_pc_ctrl), .pc_update_val(jump_pc_target), .ignore_curr_inst(jump_ignore));
    assign pc_update_control = branch_pc_ctrl | jump_pc_ctrl;
    assign pc_update_val     = jump_pc_ctrl ? jump_pc_target : branch_pc_target;
    assign ex_result_data    = jump_rw_ctrl ? jump_rw_val : alu_result;

    // [EX/MEM Reg]
    logic [2:0] mem_load_control, mem_store_control;
    logic mem_reg_write;
    logic [31:0] mem_store_data;
    logic [4:0] mem_rd_addr;
    ex_mem_reg inst_ex_mem(.clk(clk), .rst_n(rst_n), .ex_load_control(ex_load_control), .ex_store_control(ex_store_control), .ex_reg_write(ex_reg_write), .ex_alu_result(ex_result_data), .ex_rs2_val_forwarded(ex_operand_b), .ex_rd_addr(ex_rd_addr), .mem_load_control(mem_load_control), .mem_store_control(mem_store_control), .mem_reg_write(mem_reg_write), .mem_alu_result(mem_alu_result), .mem_store_data(mem_store_data), .mem_rd_addr(mem_rd_addr));

    // [MEM Stage]
    logic [31:0] mem_read_raw, mem_read_formatted, formatted_store_data;
    logic mem_re_web;
    logic [3:0] mem_byte_en;
    assign mem_re_web = (mem_store_control == `STR_NOP);
    always_comb begin
        mem_byte_en = 4'h0; formatted_store_data = 32'h0;
        if (mem_store_control == `SW) begin mem_byte_en = 4'b1111; formatted_store_data = mem_store_data; end
        else if (mem_store_control == `SH) begin mem_byte_en = (mem_alu_result[1] == 1'b0) ? 4'b0011 : 4'b1100; formatted_store_data = (mem_alu_result[1] == 1'b0) ? {16'h0, mem_store_data[15:0]} : {mem_store_data[15:0], 16'h0}; end
        else if (mem_store_control == `SB) begin
            case(mem_alu_result[1:0])
                2'b00: begin mem_byte_en = 4'b0001; formatted_store_data = {24'h0, mem_store_data[7:0]}; end
                2'b01: begin mem_byte_en = 4'b0010; formatted_store_data = {16'h0, mem_store_data[7:0], 8'h0}; end
                2'b10: begin mem_byte_en = 4'b0100; formatted_store_data = {8'h0, mem_store_data[7:0], 16'h0}; end
                2'b11: begin mem_byte_en = 4'b1000; formatted_store_data = {mem_store_data[7:0], 24'h0}; end
            endcase
        end
    end
    mem inst_dmem(.i_clk(clk), .i_rst(rst_n), .in_mem_addr(mem_alu_result[`MEM_ADDR_WD+1:2]), .in_mem_re_web(mem_re_web), .in_mem_write_data(formatted_store_data), .in_mem_byte_en(mem_byte_en), .out_mem_data(mem_read_raw));

    always_comb begin
        mem_read_formatted = mem_read_raw;
        case(mem_load_control)
            `LW:  mem_read_formatted = mem_read_raw;
            `LH:  mem_read_formatted = (mem_alu_result[1] == 1'b0) ? {{16{mem_read_raw[15]}}, mem_read_raw[15:0]} : {{16{mem_read_raw[31]}}, mem_read_raw[31:16]};
            `LHU: mem_read_formatted = (mem_alu_result[1] == 1'b0) ? {16'h0, mem_read_raw[15:0]} : {16'h0, mem_read_raw[31:16]};
            `LB: begin case(mem_alu_result[1:0])
                    2'b00: mem_read_formatted = {{24{mem_read_raw[7]}},  mem_read_raw[7:0]};
                    2'b01: mem_read_formatted = {{24{mem_read_raw[15]}}, mem_read_raw[15:8]};
                    2'b10: mem_read_formatted = {{24{mem_read_raw[23]}}, mem_read_raw[23:16]};
                    2'b11: mem_read_formatted = {{24{mem_read_raw[31]}}, mem_read_raw[31:24]};
                endcase end
            `LBU: begin case(mem_alu_result[1:0])
                    2'b00: mem_read_formatted = {24'h0, mem_read_raw[7:0]};
                    2'b01: mem_read_formatted = {24'h0, mem_read_raw[15:8]};
                    2'b10: mem_read_formatted = {24'h0, mem_read_raw[23:16]};
                    2'b11: mem_read_formatted = {24'h0, mem_read_raw[31:24]};
                endcase end
        endcase
    end

    // [MEM/WB Reg]
    logic [2:0] wb_load_control;
    logic [31:0] wb_alu_result, wb_read_data;
    mem_wb_reg inst_mem_wb(.clk(clk), .rst_n(rst_n), .mem_reg_write(mem_reg_write), .mem_load_control(mem_load_control), .mem_alu_result(mem_alu_result), .mem_read_data(mem_read_formatted), .mem_rd_addr(mem_rd_addr), .wb_reg_write(wb_reg_write), .wb_load_control(wb_load_control), .wb_alu_result(wb_alu_result), .wb_read_data(wb_read_data), .wb_rd_addr(wb_rd_addr));

    assign wb_final_data = (wb_load_control != `LD_NOP) ? wb_read_data : wb_alu_result;

    // [Hazard/Fwd Unit]
    forwarding_unit inst_fwd(.ex_rs1_addr(ex_rs1_addr), .ex_rs2_addr(ex_rs2_addr), .mem_rd_addr(mem_rd_addr), .wb_rd_addr(wb_rd_addr), .mem_reg_write(mem_reg_write), .wb_reg_write(wb_reg_write), .forward_a(forward_a), .forward_b(forward_b));
    hazard_detection_unit inst_hdu(.id_rs1_addr(id_rs1_addr), .id_rs2_addr(id_rs2_addr), .ex_rd_addr(ex_rd_addr), .ex_load_control(ex_load_control), .branch_taken(branch_pc_ctrl), .jump_taken(jump_pc_ctrl), .stall_pc(stall_pc), .stall_if_id(stall_if_id), .flush_if_id(flush_if_id), .flush_id_ex(flush_id_ex));

endmodule
