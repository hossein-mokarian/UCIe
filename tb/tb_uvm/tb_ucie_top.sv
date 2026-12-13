`timescale 1ns/1ps

module tb_ucie_top;
    
    import uvm_pkg::*;
    `include "uvm_macros.svh"
    import ucie_pkg::*;
    import ucie_tb_pkg::*;

    localparam int REPLAY_BUFF_W = {SEQ_W{1'b1}}; // Todo: CREDIT_INIT [What is the exact value of REPLAY BUFF DEPTH?]
    localparam int CNT_W = 5;
    localparam int TX_CH_DELAY = 2;
    localparam int RX_CH_DELAY = 2;

    logic clk;
    logic rst_n;


    ucie_if vif (
        .clk(clk),
        .rst_n(rst_n)
    );

    ucie_adaptor_top_v2 #(
        .REPLAY_BUFF_W(REPLAY_BUFF_W),
        .CNT_W(CNT_W),
        .TX_CH_DELAY(TX_CH_DELAY),
        .RX_CH_DELAY(RX_CH_DELAY)
    ) dut (
        //--- General ---
        .clk(clk),
        .rst_n(rst_n),

        //--- protocol layer ---
        .txn_payload(vif.txn_payload),
        .txn_len(vif.txn_len),
        .txn_valid(vif.txn_valid),
        .txn_ready(vif.txn_ready),

        //--- phy ---
        .phy_flit(vif.phy_flit),
        .phy_valid(vif.phy_valid),

        //--- status ---
        .mb_locked(vif.mb_locked),
        .nack_storm(vif.nack_storm),

        //--- channel --- 
        .corrupted_en(vif.corrupted_en),

        //--- outputs ---
        .pkt_data(vif.rx_pkt),
        .pkt_len(vif.rx_pkt_len),
        .pkt_valid(vif.rx_pkt_valid),
        .pkt_error(vif.rx_pkt_error),

        //--- deframer ---
        .deframer_ready(vif.rx_deframer_ready)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    initial begin
        uvm_config_db #(virtual ucie_if)::set(null, "*", "vif", vif);
        run_test("ucie_test_base");
    end

    initial begin
        rst_n = 1'b0;
        repeat(5) @(posedge clk);
        rst_n = 1'b1;
        repeat(5) @(posedge clk);
    end

    initial begin
        $dumpfile("tb_ucie_top.vcd");
        $dumpvars(0, tb_ucie_top);
    end    

endmodule
