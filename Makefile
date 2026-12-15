XRUN = xrun
UVM_HOME=/apps/cds/XCELIUM2409/tools.lnx86/methodology/UVM/CDNS-1.2
XRUN_FLAGS = -uvmhome $(UVM_HOME) -uvm -coverage all -sv -64bit -access +rwc -clean -nowarn DLCPTH

FILELIST = filelist.f

all:
	$(XRUN) $(XRUN_FLAGS) -f $(FILELIST) +UVM_TESTNAME=dut_test +UVM_NO_RELNOTES

gui:
	$(XRUN) $(XRUN_FLAGS) -f $(FILELIST) -gui +UVM_TESTNAME=dut_test +UVM_NO_RELNOTES

clean:
	rm -rf xrun.history xcelium.d INCA_libs *.log *.key *.shm *.vcd *.vpd worklib csrc
