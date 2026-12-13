
typedef uvm_sequencer #(ucie_item) ucie_sequencer;

class ucie_agent extends uvm_monitor;

    `uvm_component_utils(ucie_agent);

    ucie_sequencer seqr;
    ucie_driver drv;
    ucie_monitor mon;

    function new (string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        seqr = ucie_sequencer::type_id::create("seqr", this);
        drv = ucie_driver::type_id::create("drv", this);
        mon = ucie_monitor::type_id::create("mon", this);
    endfunction

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);

        drv.seq_item_port.connect(seqr.seq_item_export);
    endfunction

endclass
