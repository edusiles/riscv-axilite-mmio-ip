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
