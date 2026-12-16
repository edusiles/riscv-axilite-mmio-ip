###############################################################
## Library setup
###############################################################
set_multi_cpu_usage -local_cpu 24
set_db init_lib_search_path ../LIB/
set_db init_hdl_search_path ../../rtl/
read_libs slow_vdd1v0_basicCells.lib

###############################################################
## Output folders
###############################################################
file mkdir reports
file mkdir outputs

####################################################################
## Load Design
####################################################################
read_hdl -sv {
  mmio_axi_bridge.sv
  axi_lite_slave.sv
}

read_hdl {
  regfile_X.v
  regfile_f.v
  pc.v
  multiply.v
  MEM_WB.v
  main_decoder.v
  int2fp.v
  instruction_memory.v
  IF_ID.v
  ID_EX_FX.v
  FPU.v
  fp2int.v
  forwarding_topo_RV32IF.v
  forwarding_mux_X.v
  forwarding_mux_F.v
  forwarding_control_RV32IF.v
  extend.v
  EX_MEM_CTRL.v
  data_memory_FPU.v
  control_unit_fl.v
  alu_decoder.v
  alu.v
  adder_FPU.v
  adder.v
  topo_RV32IF_FPU.v
}

elaborate topo_RV32IF_FPU
check_design -unresolved

####################################################################
## Constraints Setup
####################################################################
read_sdc ./constraints/constraints_top.sdc

####################################################################################################
## Synthesis Effort
####################################################################################################
set_db syn_generic_effort medium
set_db syn_map_effort medium
set_db syn_opt_effort medium

####################################################################################################
## Synthesizing to generic 
####################################################################################################
syn_generic

####################################################################################################
## Synthesizing to gates
####################################################################################################
syn_map

#######################################################################################################
## Optimize Netlist
#######################################################################################################
syn_opt

#################################
### Reports
#################################
report_timing > reports/report_timing.rpt
report_power  > reports/report_power.rpt
report_area   > reports/report_area.rpt
report_qor    > reports/report_qor.rpt

#################################
### Outputs
#################################
write_db topo_RV32IF_FPU -to_file outputs/design.db
write_hdl > outputs/topo_RV32IF_FPU_netlist.v
write_sdc > outputs/topo_RV32IF_FPU_sdc.sdc
write_sdf -timescale ns -nonegchecks -recrem split -edges check_edge -setuphold split > outputs/delays.sdf

exit
