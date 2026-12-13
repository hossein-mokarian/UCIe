
class ucie_env extends uvm_env;

    `uvm_component_utils(ucie_env)

    ucie_agent agt;
    ucie_scoreboard scb;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        agt = ucie_agent::type_id::create("agt", this);
        scb = ucie_scoreboard::type_id::create("scb", this);
    endfunction

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);

        agt.mon.ap.connect(scb.ap_imp);
    endfunction

endclass
