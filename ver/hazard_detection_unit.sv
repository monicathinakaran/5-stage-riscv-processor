`include "processor_defines.sv"

module hazard_detection_unit(
    input logic [4:0] id_rs1_addr,
    input logic [4:0] id_rs2_addr,
    input logic [4:0] ex_rd_addr,
    input logic [2:0] ex_load_control,
    input logic branch_taken,
    input logic jump_taken,
    output logic stall_pc,
    output logic stall_if_id,
    output logic flush_if_id,
    output logic flush_id_ex
);

    logic load_use_hazard;

    always_comb begin
        load_use_hazard = (ex_load_control != `LD_NOP) && 
                          ((ex_rd_addr == id_rs1_addr) || (ex_rd_addr == id_rs2_addr)) && 
                          (ex_rd_addr != 5'h0);

        if (load_use_hazard) begin
            stall_pc    = 1'b1; 
            stall_if_id = 1'b1; 
            flush_id_ex = 1'b1; 
            flush_if_id = 1'b0;
        end
        else if (branch_taken || jump_taken) begin
            stall_pc    = 1'b0;
            stall_if_id = 1'b0;
            flush_if_id = 1'b1; 
            flush_id_ex = 1'b1; 
        end
        else begin
            stall_pc    = 1'b0;
            stall_if_id = 1'b0;
            flush_if_id = 1'b0;
            flush_id_ex = 1'b0;
        end
    end
endmodule
