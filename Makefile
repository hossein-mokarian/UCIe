
# Variables
SIM_DIR = sim/questa_prj
SCRIPT  = scripts/run.tcl

.PHONY: all clean sim

# Default target
all: sim

# The main simulation command
sim: 
		@echo "Starting simulation ..."
		@mkdir -p SIM_DIR
		vsim -c -do "source $(SCRIPT)"

clean:
		@echo "Cleaning up simulation artifacts ..."
		rm -rf SIM_DIR