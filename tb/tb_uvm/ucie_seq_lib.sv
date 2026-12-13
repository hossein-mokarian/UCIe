
class ucie_seq_one_flit_no_corrupt extends uvm_sequence #(ucie_item);

    `uvm_object_utils(ucie_seq_one_flit_no_corrupt)

    function new(string name="ucie_seq_one_flit_no_corrupt");
        super.new(name);
    endfunction

    task body();
        ucie_item t;

        t = ucie_item::type_id::create("txn");
        start_item(t);
        if (!t.randomize()) begin
            `uvm_fatal("SEQ", "randomize failed!")
        end
        finish_item(t);
    endtask

endclass
