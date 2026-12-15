`include "uvm_macros.svh"
import uvm_pkg::*;
import tb_package::*;

module tb_top;
  logic clk;

  initial clk = 1'b0;
  always #5 clk = ~clk;

  dut_if dut_if_inst(clk);

  // DUT real
  topo_RV32IF_FPU u_dut (
    .clk        (clk),
    .rst        (dut_if_inst.rst),
    .clk_load   (dut_if_inst.clk_load),
    .we         (dut_if_inst.we),
    .ADDR_INST  (dut_if_inst.ADDR_INST),
    .Instrucoes (dut_if_inst.Instrucoes),
    .dado       (dut_if_inst.Dado)
  );

  genvar gi;
  generate
    for (gi = 0; gi < 32; gi++) begin : g_regs_probe
      assign dut_if_inst.x_regs[gi] = u_dut.RF_X.registers[gi];
      assign dut_if_inst.f_regs[gi] = u_dut.RF_F.registers[gi];
    end
  endgenerate

  assign dut_if_inst.ifid_instr_probe = u_dut.ifid_instr;

  // Conexão das sondas AXI-Lite da Bridge MMIO
  assign dut_if_inst.stall_mem   = u_dut.stall_mem;
  assign dut_if_inst.axi_awaddr  = u_dut.axi_awaddr;
  assign dut_if_inst.axi_awvalid = u_dut.axi_awvalid;
  assign dut_if_inst.axi_awready = u_dut.axi_awready;
  assign dut_if_inst.axi_wdata   = u_dut.axi_wdata;
  assign dut_if_inst.axi_wvalid  = u_dut.axi_wvalid;
  assign dut_if_inst.axi_wready  = u_dut.axi_wready;
  assign dut_if_inst.axi_bresp   = u_dut.axi_bresp;
  assign dut_if_inst.axi_bvalid  = u_dut.axi_bvalid;
  assign dut_if_inst.axi_bready  = u_dut.axi_bready;
  assign dut_if_inst.axi_araddr  = u_dut.axi_araddr;
  assign dut_if_inst.axi_arvalid = u_dut.axi_arvalid;
  assign dut_if_inst.axi_arready = u_dut.axi_arready;
  assign dut_if_inst.axi_rdata   = u_dut.axi_s_rdata;
  assign dut_if_inst.axi_rvalid  = u_dut.axi_rvalid;
  assign dut_if_inst.axi_rready  = u_dut.axi_rready;

  initial begin
    @(negedge dut_if_inst.rst);
    u_dut.RF_F.registers[1] = 32'h40000000;
    u_dut.RF_F.registers[2] = 32'h40400000;
  end

  initial begin
    uvm_config_db#(virtual dut_if)::set(null, "*", "vif", dut_if_inst);
    run_test("dut_test");
  end

endmodule
