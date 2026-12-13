
class ucie_driver extends uvm_driver#(ucie_item);
    
    `uvm_component_utils(ucie_driver)

    virtual ucie_if vif;

    function new (string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db #(virtual ucie_if)::get(this, "", "vif", vif)) begin
            `uvm_fatal("DRV", "No vif is found!")
        end
    endfunction

    task run_phase(uvm_phase phase);
        vif.cb_drv.txn_payload <= '0;
        vif.cb_drv.txn_len <= '0;
        vif.cb_drv.txn_valid <= 1'b0;
        vif.cb_drv.rx_deframer_ready <= 1'b0;
        vif.cb_drv.corrupted_en <= 1'b0;
        @(posedge vif.rst_n);
        vif.cb_drv.rx_deframer_ready <= 1'b1;

        forever begin
            seq_item_port.get_next_item(req);
            if (req != null) begin
                drive_dut(req);
            end
            seq_item_port.item_done();
        end
    endtask

    task drive_dut(ucie_item req);
        automatic int idx;
        automatic logic [(MAX_FLITS*PAYLOAD_W)-1:0] temp_payload;

        idx = 0;
        temp_payload = '0;
        repeat(req.len) begin
            temp_payload = temp_payload | (req.chunk_data[idx] << (idx*PAYLOAD_W));
            idx++;
        end

        vif.cb_drv.txn_payload <= temp_payload;
        vif.cb_drv.txn_len <= req.len;
        vif.cb_drv.txn_valid <= 1'b1;
        // vif.cb_drv.rx_deframer_ready <= req.deframer_ready; // Todo: 
        // vif.cb_drv.corrupted_en <= req.corrupted_en;

        @(vif.cb_drv);

        while (!vif.cb_drv.txn_ready) @(vif.cb_drv);

        vif.cb_drv.txn_valid <= 1'b0;
        
    endtask

endclass
