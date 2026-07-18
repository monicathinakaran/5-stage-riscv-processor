module forwarding_unit(
    input logic [4:0] ex_rs1_addr,
    input logic [4:0] ex_rs2_addr,
    input logic [4:0] mem_rd_addr,
    input logic [4:0] wb_rd_addr,
    input logic mem_reg_write,
    input logic wb_reg_write,
    output logic [1:0] forward_a, 
    output logic [1:0] forward_b
);

    always_comb begin
        if (mem_reg_write && (mem_rd_addr != 5'h0) && (mem_rd_addr == ex_rs1_addr)) begin
            forward_a = 2'b10; 
        end
        else if (wb_reg_write && (wb_rd_addr != 5'h0) && (wb_rd_addr == ex_rs1_addr)) begin
            forward_a = 2'b01; 
        end
        else begin
            forward_a = 2'b00; 
        end

        if (mem_reg_write && (mem_rd_addr != 5'h0) && (mem_rd_addr == ex_rs2_addr)) begin
            forward_b = 2'b10;
        end
        else if (wb_reg_write && (wb_rd_addr != 5'h0) && (wb_rd_addr == ex_rs2_addr)) begin
            forward_b = 2'b01;
        end
        else begin
            forward_b = 2'b00;
        end
    end
endmodule
