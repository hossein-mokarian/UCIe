
import ucie_pkg::*;

interface ucie_if(
    input logic clk,
    input logic rst_n
);

    //--- link fsm ---
    logic      mb_locked;

    //--- Abstract layer ---
    logic [MAX_FLITS*PAYLOAD_W-1:0] txn_payload;
    logic [$clog2(MAX_FLITS)-1:0]   txn_len;
    logic                           txn_valid;
    logic                           txn_ready;  // from DUT

    //--- TX adaptor ---
    ucie_flit_t phy_flit;
    logic       phy_valid;
    logic       nack_storm;

    //--- RX adaptor ---
    logic             rx_ack;
    logic [SEQ_W-1:0] rx_ack_seq;
    logic             rx_nack;
    logic [SEQ_W-1:0] rx_nack_seq;
    logic             rx_credit_return;

    logic             rx_deframer_ready; // from TB

    logic [MAX_FLITS*PAYLOAD_W-1:0] rx_pkt;
    logic [$clog2(MAX_FLITS):0]     rx_pkt_len;
    logic                           rx_pkt_valid;
    logic                           rx_pkt_error;

    //--- Channel ---
    logic       corrupted_en;

    clocking cb_drv @(posedge clk);
        default input #1step output #0;

        output txn_payload, txn_len, txn_valid;
        input  txn_ready;
        output mb_locked, rx_deframer_ready, corrupted_en;
    endclocking

    clocking cb_mon @(posedge clk);
        default input #1step;

        input mb_locked;
        input txn_payload, txn_len, txn_valid, txn_ready;
        input phy_flit, phy_valid;
        input nack_storm;
        input rx_ack, rx_ack_seq, rx_nack, rx_nack_seq, rx_credit_return;
        input rx_deframer_ready;
        input rx_pkt, rx_pkt_len, rx_pkt_valid, rx_pkt_error;
        input corrupted_en;
    endclocking

    modport MP_DRV (clocking cb_drv, input rst_n);
    modport MP_MON (clocking cb_mon, input rst_n);

endinterface
