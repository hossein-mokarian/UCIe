
# Variables
SIM_DIR = sim/questa_prj
SCRIPT  = scripts/run.tcl

SIM_ARGS = -c -voptargs="+acc"
WAVE_CMD = add wave /tb_ucie_top/vif; add wave /tb_ucie_top/env*; run -all; quit

.PHONY: all clean sim

# Default target
all: sim

# The main simulation command
sim: 
		@echo "Starting simulation ..."
		@mkdir -p SIM_DIR
# 		@cd SIM_DIR 							// Todo:
		vsim -c -do "source $(SCRIPT)"

clean:
		@echo "Cleaning up simulation artifacts ..."
		rm -rf SIM_DIR

run_tb_uvm:
		@echo "Starting UVM simulation ..."
		@mkdir -p SIM_DIR
# 		@cd SIM_DIR								// Todo:
		vlog -sv -f ../../scripts/tb_uvm.f
		vsim $(SIM_ARGS) -do "$(WAVE_CMD)" work.tb_ucie_top
