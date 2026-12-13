
class ucie_scoreboard extends uvm_scoreboard;

    `uvm_component_utils(ucie_scoreboard)

    uvm_analysis_imp #(ucie_item, ucie_scoreboard) ap_imp;

    function new(string name, uvm_component parent);
        super.new(name, parent);
        ap_imp = new("ap_imp", this);
    endfunction

    function void write(ucie_item t);

    endfunction

    function void check_phase(uvm_phase phase);

    endfunction

    function void report_phase(uvm_phase phase);

    endfunction

endclass
