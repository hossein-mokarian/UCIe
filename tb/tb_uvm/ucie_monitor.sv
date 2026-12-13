
class ucie_monitor extends uvm_monitor;

    `uvm_component_utils(ucie_monitor)

    virtual ucie_if vif;
    uvm_analysis_port #(ucie_item) ap;

    function new(string name, uvm_component parent);
        super.new(name, parent);
        ap = new("ap", this);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db #(virtual ucie_if)::get(this, "", "vif", vif)) begin
            `uvm_fatal("MON", "No vif is found!")
        end
    endfunction

    task run_phae(uvm_phase phase);
        ucie_item t;
        automatic int idx;

        @(posedge vif.rst_n);

        forever begin
            @(vif.cb_mon);
            if (vif.cb_mon.txn_valid && vif.cb_mon.txn_ready) begin
                t = ucie_item::type_id::create("item");

                idx = 0;
                repeat (vif.cb_mon.txn_len) begin
                    t.chunk_data[idx] = vif.cb_mon.txn_payload >> (idx*PAYLOAD_W);
                    idx++;
                end
                t.len = vif.cb_mon.txn_len;
                
                ap.write(t);
            end
        end
    endtask

endclass
