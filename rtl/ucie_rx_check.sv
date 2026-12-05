
import ucie_pkg::*;

module ucie_rx_check(
    //--- General --
    input logic clk,
    input logic rst_n,

    //--- link status ---
    input logic link_active,

    //--- tx side ---
    input ucie_flit_t flit_in,
    input logic flit_valid,

    //--- output ---
    output logic sop,
    output logic eop,
    output logic [PAYLOAD_W-1:0] payload_out,
    output logic payload_valid,
    input logic fifo_full,
    input logic fifo_empty,
    input logic fifo_pop,

    //-- status ---
    output logic ack,
    output logic [SEQ_W-1:0] ack_seq,
    output logic nack,
    output logic [SEQ_W-1:0] nack_seq,
    output logic credit_return
);
    
    logic [CRC_W-1:0] expected_crc;
    logic crc_valid;
    
    logic check;

    logic [SEQ_W-1:0] expected_seq;
    logic seq_valid;


    //--- crc ---
    assign expected_crc = calc_crc16_f({flit_in.seq, flit_in.sop, flit_in.eop, flit_in.payload});
    assign crc_valid = (flit_in.crc == expected_crc);

    //--- activation ---
    assign check = flit_valid && link_active;

    //--- seq ---
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            expected_seq <= 0;
        end else if (ack) begin
            expected_seq <= expected_seq + 1;
        end
    end

    assign seq_valid = (flit_in.seq == expected_seq);

    //--- ack ---
    assign ack = check && seq_valid && crc_valid;
    assign ack_seq = flit_in.seq;

    //--- nack ---
    assign nack = check && (!seq_valid || !crc_valid);
    assign nack_seq = expected_seq;

    //--- payload ---
    assign sop = flit_in.sop;
    assign eop = flit_in.eop;
    assign payload_out = flit_in.payload;
    assign payload_valid = ack && !fifo_full; // Todo: 

    //--- credit ---
    assign credit_return = fifo_pop && !fifo_empty; // ack || nack; // Todo: Do I need to consider nack?

    //--- SVA ---

    property p_payload_valid;
        @(posedge clk) disable iff (!rst_n)
        payload_valid |-> ack;
    endproperty

    property p_credit_return;
        @(posedge clk) disable iff (!rst_n)
        credit_return |-> (fifo_pop && !fifo_empty);
    endproperty

    property p_nack_seq;
        @(posedge clk) disable iff (!rst_n)
        nack |-> (nack_seq == $past(expected_seq));
    endproperty
    

    a_payload_valid: assert property(p_payload_valid) 
        else $error("payload_valid is high without ack.");

    a_credit_return: assert property(p_credit_return)
        else $error("credit_return is high without pop from fifo.");
    
    a_nack_seq: assert property(p_nack_seq)
        else $error("nack_seq is wrong.");

endmodule
