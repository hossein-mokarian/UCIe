
class ucie_test_base extends uvm_test;

    `uvm_component_utils(ucie_test_base)

    ucie_env env;

    function new(string name="ucie_test_base", uvm_component parent=null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        env = ucie_env::type_id::create("env", this);
    endfunction

    virtual task run_seq();
        ucie_seq_one_flit_no_corrupt seq = ucie_seq_one_flit_no_corrupt::type_id::create("seq");
        seq.start(env.agt.seqr);
    endtask

    task run_phase(uvm_phase phase);
        phase.raise_objection(this);
        run_seq();
        phase.drop_objection(this);
    endtask

endclass
