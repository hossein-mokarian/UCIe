# scripts/run.tcl

# Got to the project directory
cd ../sim/questa_prj

# Create working directory
if [file exist work] {
    vdel -all
}
vlib work

# Compile RTLs and TBs
vlog -sv -f ../../scripts/rtl.f
vlog -sv -f ../../scripts/tb.f

# Run simulation
vsim -voptargs="+acc" work.tb_ucie_adapter_v2
add wave -r /*
run -all

# vsim -c -voptargs="+acc" -do "add wave -r /*; run -all; quit -f" work.tb_ucie_adaptor_v2
# vsim -c -voptargs="+acc" -do "add wave /tb_ucie_top/vif; add wave /tb_ucie_top/env*; run -all; quit" work.tb_ucie_top
