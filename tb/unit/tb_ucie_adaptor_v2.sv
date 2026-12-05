`timescale 1ns/1ps

import ucie_pkg::*;

module tb_ucie_adaptor_v2;

    localparam int REPLAY_BUFF_W = {SEQ_W{1'b1}}; // Todo: CREDIT_INIT [What is the exact value of REPLAY BUFF DEPTH?]
    localparam int CNT_W = 5;
    localparam int TX_CH_DELAY = 2;
    localparam int RX_CH_DELAY = 2;

    logic clk;
    logic rst_n;

    //--- protocol layer ---
    logic [MAX_FLITS*PAYLOAD_W-1:0] txn_payload;
    logic [$clog2(MAX_FLITS)-1:0] txn_len;
    logic txn_valid;
    logic txn_ready;

    //--- phy ---
    ucie_flit_t phy_flit;
    logic phy_valid;

    //--- status ---
    logic mb_locked;
    // logic link_active;
    logic nack_storm;

    //--- ctrl ---
    logic corrupted_en;

    //--- outputs ---
    logic [(MAX_FLITS*PAYLOAD_W)-1:0] pkt_data;
    logic [$clog2(MAX_FLITS):0] pkt_len;
    logic pkt_valid;
    logic pkt_error;

    //--- deframer ---
    logic deframer_ready;

    integer failures;
    ucie_flit_t exp_flit;
    logic[SEQ_W-1:0] exp_seq;
    logic[SEQ_W-1:0] exp_latest_seq;
    logic exp_sop;
    logic exp_eop;
    logic exp_pkt_state;
    logic exp_in_pkt_mode;
    logic [$clog2(MAX_FLITS)-1:0] exp_flit_cnt;
    logic [PAYLOAD_W-1:0] exp_chunk_data;
    logic [$clog2(CREDIT_INIT)-1:0] exp_credit_count;
    logic exp_credit_grant;
    logic exp_replay_mode;
    ucie_flit_t exp_replay_buff[REPLAY_BUFF_W];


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
        .txn_payload(txn_payload),
        .txn_len(txn_len),
        .txn_valid(txn_valid),
        .txn_ready(txn_ready),

        //--- phy ---
        .phy_flit(phy_flit),
        .phy_valid(phy_valid),

        //--- status ---
        .mb_locked(mb_locked),
        .nack_storm(nack_storm),

        //--- channel --- 
        .corrupted_en(corrupted_en),

        //--- outputs ---
        .pkt_data(pkt_data),
        .pkt_len(pkt_len),
        .pkt_valid(pkt_valid),
        .pkt_error(pkt_error),

        //--- deframer ---
        .deframer_ready(deframer_ready)
    );

    
    initial clk = 0;
    always #5 clk = ~clk;


    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            exp_seq <= '0;
            exp_latest_seq <= 0;
        end else if (!exp_replay_mode && dut.rx_nack_chann) begin
            exp_seq <= dut.rx_nack_seq;
            exp_latest_seq <= exp_seq;
        end else if (phy_valid) begin
            exp_seq <= exp_seq + 1;
        end
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            exp_replay_mode <= 1'b0;
        end else if ((exp_replay_mode && (exp_seq + 1 == exp_latest_seq)) || nack_storm) begin
            exp_replay_mode <= 1'b0;
        end else if (!exp_replay_mode && dut.rx_nack_chann) begin
            exp_replay_mode <= 1'b1;
        end
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (int i = 0; i < REPLAY_BUFF_W; i++) begin
                exp_replay_buff[i] <= '0;
            end
        end else if (!exp_replay_mode && phy_valid && dut.link_active) begin
            exp_replay_buff[exp_seq] <= phy_flit;
        end
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            exp_credit_count <= CREDIT_INIT;
        // end else if (dut.rx_credit_return_chann) begin
        //     exp_credit_count <= exp_credit_count + 1;
        // end else if (phy_valid && !exp_replay_mode) begin
        //     exp_credit_count <= exp_credit_count - 1;
        end else if (phy_valid || dut.rx_credit_return_chann) begin // Todo: 
            exp_credit_count <= exp_credit_count - ((phy_valid && !exp_replay_mode) ? 1'b1 : 1'b0) + (dut.rx_credit_return_chann ? 1'b1 : 1'b0);
        end
    end

    assign exp_credit_grant = !(exp_credit_count == '0);

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            exp_pkt_state <= 1'b0;
        end else if (exp_pkt_state && txn_len == 1'd1) begin
            exp_pkt_state <= 1'b0;
        end else if (exp_pkt_state && exp_flit_cnt == txn_len || exp_flit_cnt == MAX_FLITS) begin
            exp_pkt_state <= 1'b0;
        end else if (dut.link_active && txn_valid && dut.ctrl_ready) begin
            exp_pkt_state <= 1'b1;
        end
    end

    assign exp_in_pkt_mode = exp_pkt_state;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            exp_flit_cnt <= '0;
        end else if (exp_flit_cnt == txn_len || exp_flit_cnt == MAX_FLITS) begin
            exp_flit_cnt <= '0;
        end else if (exp_in_pkt_mode) begin
            exp_flit_cnt <= exp_flit_cnt + 1'b1;
        end else begin
            exp_flit_cnt <= '0;
        end
    end

    assign exp_sop = exp_in_pkt_mode && (exp_flit_cnt == '0);
    assign exp_eop = exp_in_pkt_mode && ((exp_flit_cnt == txn_len - 1) || ( txn_len == 'd1));
    assign exp_chunk_data = (txn_payload >> (exp_flit_cnt*PAYLOAD_W)) & {PAYLOAD_W{1'b1}};

    always_comb begin
        exp_flit = '0;
        if (txn_valid) begin
            exp_flit.seq = exp_seq;
            exp_flit.sop = exp_sop;
            exp_flit.eop = exp_eop;
            exp_flit.payload = exp_chunk_data;
            exp_flit.crc = calc_crc16_f({exp_flit.seq, exp_flit.sop, exp_flit.eop, exp_flit.payload});
        end
    end

    always_ff @(negedge clk or negedge rst_n) begin
        if (!rst_n) begin
            // Nothing to do
        end else if (phy_valid || dut.rx_credit_return_chann || dut.rx_nack_chann || pkt_valid || pkt_error) begin
            $display("\n========================================");
            $display("[INFO] Status signals / time=%t", $time);
            $display("[INFO] phy_valid = %b", phy_valid);
            $display("[INFO] rx_credit_return_chann = %b", dut.rx_credit_return_chann);
            if (dut.rx_ack_chann) $display("[INFO] ack_seq = %d", dut.rx_ack_seq_chann);
            $display("[INFO] rx_nack_chann = %b", dut.rx_nack_chann);
            if (dut.rx_nack_chann) $display("[INFO] nack_seq = %d", dut.rx_nack_seq_chann);
            $display("[INFO] credit_count -> exp = %d, got = %d", exp_credit_count, dut.tx_ctrl.credit_count);
            $display("[INFO] credit_grant -> exp = %b, got = %b", exp_credit_grant, dut.tx_ctrl.credit_grant);
            $display("[INFO] replay_mode -> exp = %b", exp_replay_mode);
            if (exp_replay_mode) $display("[INFO] REPLAY MODE");
            else                 $display("[INFO] NEW FLIT MODE");
            if(pkt_valid) $display("[INFO] pkt_valid = 1, pkt_len = %d, pkt_data = %h", pkt_len, pkt_data);
            if(pkt_error) $display("[INFO] pkt_error = 1");
        end
    end

    always_ff @(negedge clk or negedge rst_n) begin
        if (!rst_n) begin
            failures = 0;
        end else if (phy_valid) begin
            $display("\n========================================");
            $display("[INFO] Sending data ... / time=%t", $time);
            $display("[INFO] seq_next -> exp = %d, got = %d", exp_seq, dut.seq_next);
            $display("{INFO} sop -> exp = %b, got = %b", exp_sop, dut.sop);
            $display("{INFO} eop -> exp = %b, got = %b", exp_eop, dut.eop);
            $display("[INFO] flit_cnt -> exp = %d, got = %d", exp_flit_cnt, dut.tx_packetizer.flit_cnt);
            $display("[INFO] txn_len = %d", txn_len);
            $display("[INFO] chunk_data -> exp = %h, got = %h", exp_chunk_data, dut.chunk_data);
            $display("[INFO] phy_flit -> exp = %h, got = %h", exp_flit, phy_flit);
            if (corrupted_en) $display("[INFO] Corruption is ACTIVE.");
            else              $display("[INFO] Corruption is INACTIVE.");
            
            if (!exp_replay_mode) begin
                assert (phy_flit == exp_flit)
                    else begin
                        $error("[FAIELD] Incorrect phy_flit in new flit mode");
                        failures++;
                    end
            end else begin
                $display("[INFO] exp_replay_buff[exp_seq] = %h", exp_replay_buff[exp_seq]);
                assert (phy_flit == exp_replay_buff[exp_seq])
                    else begin
                        $error("[FAIELD] Incorrect phy_flit in replay mode");
                        failures++;
                    end
            end
        end
    end


    task delay_in_cycles(integer cycles);
        repeat(cycles) @(posedge clk);
    endtask

    task send_payload(logic [MAX_FLITS*PAYLOAD_W-1:0] payload, logic [$clog2(MAX_FLITS)-1:0] len);
        txn_payload = payload;
        txn_len = len;
        txn_valid = 1'b1;
        @(posedge clk);
        while(!txn_ready) @(posedge clk);
        txn_valid = 1'b0;
    endtask


    initial begin

        $timeformat(-9, 2, "ns");
        
        //--- init ---
        rst_n = 1'b0;
        mb_locked = 1'b0;
        corrupted_en = 1'b0;
        txn_payload = '0;
        txn_len = 'd1;
        txn_valid = 1'b0;
        deframer_ready = 1'b1;
        // failures = 0;

        //--- reset ---
        delay_in_cycles(5);
        rst_n = 1'b1;
        delay_in_cycles(5);

        //--- Test 1: no txn_ready when active_link is zero ---
        $display("\n=== TEST 1: NO txn_ready WHEN active_link IS ZERO ===");
        delay_in_cycles(2);
        txn_payload = 'h55;
        txn_len = 'd1;
        txn_valid = 1'b1;
        corrupted_en = 1'b0;

        repeat (50) begin
            if (!txn_ready) @(posedge clk);
        end
        txn_valid = 1'b0;

        $display("\n+++ TEST 1: RESULT +++");
        $display("[INFO] time=%t", $time);
        if (!txn_ready) begin
            $display("[SUCCESSFUL] txn_ready is not high when link_active is zero.");
        end else begin
            $error("[FAILED] link_active is not high but we have txn_ready!!");
        end

        //--- MB Training ---
        $display("\n[INFO] MB Training ...");
        mb_locked = 1'b0;
        while(dut.fsm.state != S_MBINIT) @(posedge clk);
        delay_in_cycles(4);
        mb_locked = 1'b1;
        @(posedge clk)
        mb_locked = 1'b0;
        while(!dut.link_active) @(posedge clk); // Todo: Add timeout
        $display("[INFO] link_fsm is in ACTIVE state.");

        //--- Test 2: send one flit without corruption ---
        $display("\n=== TEST 2: SEND ONE FLIT & NO CORRUPTION ===");
        delay_in_cycles(1);
        send_payload('h55, 'd1);

        while(!dut.rx_ack_chann) @(posedge clk);
        $display("\n+++ TEST 2: RESULT +++");
        $display("[INFO] time=%t", $time);
        if (dut.rx_ack_chann) begin
            $display("[SUCCESSFUL] RX sends ack correctly. ack_seq = %d", dut.rx_ack_seq_chann);
        end else begin
            $error("[FAIELD] No ack for correct flit!");
            // failures++;
        end

        //--- Test 3: send one flit with corruption ---
        $display("\n=== TEST 3: SEND ONE FLIT & CORRUPTION ===");
        delay_in_cycles(1);
        corrupted_en = 1'b1;
        send_payload('h66, 'd1);
        corrupted_en = 1'b0;

        while(!dut.rx_nack_chann) @(posedge clk);
        $display("\n+++ TEST 3: RESULT +++");
        $display("[INFO] time=%t", $time);
        if (dut.rx_nack_chann) begin
            $display("[SUCCESSFUL] RX sends nack correctly. nack_seq = %d", dut.rx_nack_seq_chann);
        end else begin
            $error("[FAIELD] No nack for incorrect flit!");
            // failures++;
        end

        while(!dut.rx_ack_chann) @(posedge clk);
        if (dut.rx_ack_chann) begin
            $display("[SUCCESSFUL] RX sends ack correctly for replay mode. ack_seq = %d", dut.rx_ack_seq_chann);
        end else begin
            $error("[FAIELD] No ack for correct flit in replay mode!");
            // failures++;
        end

        //--- Test 4: back pressure ----
        $display("\n=== TEST 4: BACK PRESSURE ===");
        delay_in_cycles(1);
        corrupted_en = 1'b0;
        txn_payload = 'h00;
        repeat(CREDIT_INIT + (CREDIT_INIT / (TX_CH_DELAY + RX_CH_DELAY)) + TX_CH_DELAY) begin
        // while(dut.tx_ctrl.credit_grant) begin // Todo: Use exp_credit_grant and add timeout
            send_payload(txn_payload + 1, 'd1);
        end

        $display("\n+++ TEST 4: RESULT +++");
        $display("[INFO] time=%t", $time);
        delay_in_cycles(4);

        //--- Test 5: Multiple flits ---
        $display("\n=== TEST 5: MULTIPLE FLITS ===");
        delay_in_cycles(1);
        corrupted_en = 1'b0;
        txn_payload[(4*PAYLOAD_W-1):(3*PAYLOAD_W)] = {PAYLOAD_W{1'b0}};
        txn_payload[(3*PAYLOAD_W-1):(2*PAYLOAD_W)] = 'd3;
        txn_payload[(2*PAYLOAD_W-1):(1*PAYLOAD_W)] = 'd2;
        txn_payload[(1*PAYLOAD_W-1):(0*PAYLOAD_W)] = 'd1;
        send_payload(txn_payload, MAX_FLITS - 1);
        
        while(!pkt_valid && !pkt_error) @(posedge clk); // TODO: Add timeout
        $display("\n+++ TEST 5: RESULT +++");
        $display("[INFO] time=%t", $time);
        
        if (pkt_valid) begin
            if (pkt_data == txn_payload && pkt_len == txn_len) begin
                $display("[SUCCESSFUL] correct pkt_data and pkt_len");
            end else begin
                $error("[FAILED] Incorrect pkt_data or pkt_len");
            end
        end

        if (pkt_error) begin
            $error("[FAILED] pkt_error is high!!");
        end
        delay_in_cycles(1);

        //--- Test 6: nack storm ---
        $display("\n=== TEST 6: NACKSTORM ===");
        delay_in_cycles(1);
        corrupted_en = 1'b1;
        txn_payload = 'h77;
        send_payload(txn_payload, 'd1);

        while(!nack_storm) @(posedge clk); // Todo: Add timeout
        corrupted_en = 1'b0;
        $display("\n+++ TEST 6: RESULT +++");
        $display("[INFO] time=%t", $time);
        if (nack_storm) begin
            $display("[SUCCESSFUL] nack_storm is high correctly");
        end else begin
            $error("[FAILED] no nack_storm!");
            // failures++;
        end

        $display("[INFO] Retarin state to active state transition ...");
        delay_in_cycles(2);
        mb_locked = 1'b1;
        delay_in_cycles(1);
        mb_locked = 1'b0;
        while(!dut.link_active) @(posedge clk); // Todo: Add timeout
        if (dut.link_active) begin
            $display("[SUCCESSFUL] active_link = 1, link_fsm goes back to the ACTIVE state");
        end else begin
            $error("[FAILED] no transition to ACTIVE state!");
            // failures++;
        end

        //--- Test 7: nack in replay mode ---
        $display("\n=== TEST 7: NACK IN REPLAY MODE ===");
        delay_in_cycles(1);
        corrupted_en = 1'b1;
        txn_payload = 'h88;
        send_payload(txn_payload, 'd1);
        txn_payload = 'h99;
        send_payload(txn_payload, 'd1);
        corrupted_en = 1'b0;

        $display("\n+++ TEST 7: RESULT +++");
        $display("[INFO] time=%t", $time);
        $display("[INFO] Check it: 2 nacks with different seq, first nack --> replay mode, second nack --> inc nack storm cnt");
        delay_in_cycles(10);

        //--- Test 8: deframer is not ready ---
        $display("\n=== TEST8: DEFRAMER IS NOT READY ===");
        delay_in_cycles(1);
        deframer_ready = 1'b0;
        corrupted_en = 1'b0;
        txn_payload = {{PAYLOAD_W{1'b0}}, {PAYLOAD_W/8{8'h33}}, {PAYLOAD_W/8{8'h22}}, {PAYLOAD_W/8{8'h11}}};
        send_payload(txn_payload, 'd3);
        while(!dut.rx_ack_chann); // Todo: Add timeout
        deframer_ready = 1'b1;
        delay_in_cycles(1);
        deframer_ready = 1'b0;
        delay_in_cycles(3);
        deframer_ready = 1'b1;

        while(!pkt_valid && !pkt_error) @(posedge clk); // TODO: Add timeout
        $display("\n+++ TEST 8: RESULT +++");
        $display("[INFO] time=%t", $time);
        
        if (pkt_valid) begin
            if (pkt_data == txn_payload && pkt_len == txn_len) begin
                $display("[SUCCESSFUL] correct pkt_data and pkt_len");
            end else begin
                $error("[FAILED] Incorrect pkt_data or pkt_len");
            end
        end

        if (pkt_error) begin
            $error("[FAILED] pkt_error is high!!");
        end
        delay_in_cycles(1);

        //--- The end ---
        $display("\n=== THE END ===");
        if (failures == 0) begin
            $display("\nAll tests passed (0 failures).");
        end else begin
            $display("\nTests failed: %d failures.", failures);
        end
        $display("\n===============");

        delay_in_cycles(10);
        $finish;

    end
    
    initial begin
        $dumpfile("tb_ucie_adaptor_v2.vcd");
        $dumpvars(0, tb_ucie_adaptor_v2);
    end    

endmodule
