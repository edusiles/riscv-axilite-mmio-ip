# Cadence Genus(TM) Synthesis Solution, Version 22.17-s071_1, built Sep 12 2024 12:37:05

# Date: Wed Dec 16 15:08:44 2026
# Host: LSE-prof (x86_64 w/Linux 4.18.0-553.137.1.el8_10.x86_64) (4cores*8cpus*1physical cpu*Intel(R) Core(TM) i7-3770 CPU @ 3.40GHz 8192KB)
# OS:   Rocky Linux release 8.10 (Green Obsidian)

set_db init_lib_search_path ../LIB/; read_libs slow_vdd1v0_basicCells.lib; read_db outputs/design.db; write_hdl > outputs/topo_RV32IF_FPU_netlist.v; write_sdc > outputs/topo_RV32IF_FPU_sdc.sdc; write_sdf -timescale ns -nonegchecks -recrem split -edges check_edge -setuphold split > outputs/delays.sdf; exit
