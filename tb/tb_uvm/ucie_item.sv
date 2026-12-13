
class ucie_item extends uvm_sequence_item;

    rand bit [2:0] len;
    rand logic [PAYLOAD_W-1:0] chunk_data[];

    // rand bit deframer_ready;
    // rand bit corrupted_en;

    constraint c_len {
        len inside {[1:4]};
        chunk_data.size() == len;
    };

    `uvm_object_utils_begin(ucie_item)
        `uvm_field_int(len, UVM_ALL_ON)
    `uvm_object_utils_end

    function new(string name="ucie_item");
        super.new(name);
    endfunction

endclass
