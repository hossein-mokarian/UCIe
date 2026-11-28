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
vlog -sv ../../tb/tb_ucie_tx.sv
vlog -sv ../../tb/tb_ucie_rx.sv
vlog -sv ../../tb/tb_ucie_loopback.sv
vlog -sv ../../tb/tb_ucie_adapter_v1.sv
vlog -sv ../../tb/tb_ucie_adapter_v2.sv

# Run simulation
vsim work.tb_ucie_adapter_v2
add wave -r /*
run -all
