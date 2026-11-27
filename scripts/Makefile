
run_uci_adapter_v2_tb:
	cd ../tb/unit && \
	iverilog -g2012 -o tb_uci_adapter_v2.vvp \
		../../rtl/ucie_pkg.sv \
		tb_ucie_adapter_v2.sv \
		../../rtl/ucie_adapter_top_v2.sv \
		../../rtl/ucie_link_fsm.sv \
		../../rtl/ucie_tx_packetizer.sv \
		../../rtl/ucie_tx_framer_v2.sv \
		../../rtl/ucie_tx_ctrl.sv \
		../../rtl/ucie_rx_ckeck.sv \
		../../rtl/ucie_rx_deframer.sv \
		../../rtl/ucie_chan.sv && \
	vvp tb_uci_adapter_v2.vvp
	gtkwave.exe tb_uci_adapter_v2.vcd

# 	 -gno-assertions or -gsupported-assertions
