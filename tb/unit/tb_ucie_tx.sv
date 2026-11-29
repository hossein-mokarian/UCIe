`timescale 1ns/1ps

import ucie_pkg::*;

module tb_ucie_tx;

    localparam int REPLAY_BUFF_W = {SEQ_W{1'b1}}; // Todo: CREDIT_INIT [What is the exact value of REPLAY BUFFER DEPTH?]
    localparam int CNT_W = 5;

    logic clk;
    logic rst_n;

    logic link_active; // tb
    logic [PAYLOAD_W-1:0] txn_payload; // tb
    logic txn_valid; // tb
    logic ack; // tb
    logic [SEQ_W-1:0] ack_seq; // tb
    logic nack; // tb
    logic [SEQ_W-1:0] nack_seq; // tb
    logic credit_return; // tb
    
    ucie_flit_t new_flit; // framer

    logic txn_ready; // ctrl
    logic [SEQ_W-1:0] seq_next; // ctrl
    logic nack_storm; // ctrl
    ucie_flit_t phy_flit;  // ctrl
    logic phy_valid;  // ctrl

    integer failures;


    uice_tx_framer dut_tx_framer (
        //--- General ----
        .clk(clk),
        .rst_n(rst_n),

        //--- slicer ---
        .sop(1'b1),
        .eop(1'b1),
        .payload(txn_payload),

        //--- ctrl ---
        .seq_next(seq_next),

        //--- flit ---
        .flit_out(new_flit)
    );

    ucie_tx_ctrl #(
        .REPLAY_BUFF_W(REPLAY_BUFF_W),
        .CNT_W(CNT_W)
    ) dut_tx_ctrl (
        //--- General ---
        .clk(clk),
        .rst_n(rst_n),

        //--- protocol layer ---
        .txn_valid(txn_valid),
        .txn_ready(txn_ready),

        //--- rx ---
        .ack(ack),
        .ack_seq(ack_seq),
        .nack(nack),
        .nack_seq(nack_seq),
        .credit_return(credit_return),

        //--- tx framer ---
        .seq_next(seq_next),
        .new_flit(new_flit),

        //--- phy ---
        .phy_flit(phy_flit),
        .phy_valid(phy_valid),

        //--- status ---
        .link_active(link_active),
        .nack_storm(nack_storm)

    );

    initial clk = 0;
    always #5 clk = ~clk;


    task send_payload(logic [PAYLOAD_W-1:0] payload);
        txn_payload = payload;
        txn_valid = 1'b1;
        @(posedge clk);
        while (!txn_ready && !nack_storm && link_active && dut_tx_ctrl.credit_grant) @(posedge clk); // Todo: Add timeout
        txn_valid = 1'b0;
    endtask

    task wait_for_phy_valid;
        while(!phy_valid && link_active && dut_tx_ctrl.credit_grant) @(posedge clk);  // Todo: Add timeout
    endtask

    task delay_in_cycles(integer cycles);
        repeat(cycles) @(posedge clk);
    endtask

    task send_ack(logic [SEQ_W-1:0] seq);
        ack = 1'b1;
        nack = 1'b0;
        ack_seq = seq;
        credit_return = 1'b1;
        delay_in_cycles(1);
        ack = 1'b0;
        credit_return = 1'b0;
    endtask

    task send_nack(logic [SEQ_W-1:0] seq);
        ack = 1'b0;
        credit_return = 1'b0;
        nack = 1'b1;
        nack_seq = seq;
        delay_in_cycles(1);
        nack = 1'b0;
    endtask


    initial begin

        //--- init ---
        link_active = 1'b0;
        txn_payload = '0;
        txn_valid = 1'b0;
        ack = 1'b0;
        ack_seq = '0;
        nack = 1'b0;
        nack_seq = '0;
        credit_return = 1'b0;
        failures = 0;

        //--- reset ---
        rst_n = 1'b0;
        delay_in_cycles(5);
        rst_n = 1'b1;
        delay_in_cycles(5);

        //--- active state ---
        link_active = 1'b1;

        //--- Test 1: send 1 payload and get ack ---
        $display("\n=== TEST 1: ONE PAYLOAD & ACK ===");
        delay_in_cycles(1);
        send_payload('h01);
        wait_for_phy_valid();
        delay_in_cycles(4);
        send_ack(seq_next - 1);

        //--- Test 2: send 1 payload and get nack ---
        $display("\n=== TEST 2: ONE PAYLOAD & NACK ===");
        delay_in_cycles(1);
        send_payload('h02);
        nack_seq = seq_next;
        wait_for_phy_valid();
        delay_in_cycles(4);
        send_nack(nack_seq);
        wait_for_phy_valid();
        send_ack(nack_seq);

        //--- Test 3: send multiple payloads ---
        $display("\n=== TEST 3: MULTIPLE PAYLOADS WITH ACKS ===");
        repeat(5) begin
            delay_in_cycles(1);
            send_payload(txn_payload + 1);
            wait_for_phy_valid();
            delay_in_cycles(4);
            send_ack(seq_next - 1);
        end

        //--- Test 4: backpressure ---
        $display("\n=== TEST 4: CREDIT-BASED FLOW CONTROL ===");
        repeat (CREDIT_INIT + 1) begin
            send_payload(txn_payload + 1);
            wait_for_phy_valid();
        end

        //--- Test 5: nackstorm ---
        $display("\n=== TEST 5: NACKSTORM ===");
        nack_seq = seq_next;
        repeat(NACK_STORM_THRESH) begin
            send_payload(txn_payload + 1);
            wait_for_phy_valid();
            delay_in_cycles(4);
            send_nack(nack_seq);
        end

        //--- The end ---
        $display("\n=== THE END ===");
        if (failures == 0) begin
            $display("\nAll testes passed (0 failures).");
        end else begin
            $display("\nTestes failed: %d failures.", failures);
        end

        delay_in_cycles(10);
        $finish;

    end

    initial begin
        $dumpfile("tb_ucie_tx.vcd");
        $dumpvars(0, tb_ucie_tx);
    end

endmodule
