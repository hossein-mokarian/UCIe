`timescale 1ns/1ps

import ucie_pkg::*;

module tb_ucie_rx;

    logic clk;
    logic rst_n;

    logic link_active; // tb
    ucie_flit_t flit_in; // tb
    logic flit_valid; // tb

    logic sop; // dut
    logic eop; // dut
    logic [PAYLOAD_W-1:0] payload_out; // dut
    logic payload_valid; // dut

    logic ack; // dut
    logic [SEQ_W-1:0] ack_seq; // dut
    logic nack; // dut
    logic [SEQ_W-1:0] nack_seq; // dut
    logic credit_return; // dut

    integer failures;


    ucie_rx_check dut (
        //--- General --
        .clk(clk),
        .rst_n(rst_n),

        //--- link status ---
        .link_active(link_active),

        //--- tx side ---
        .flit_in(flit_in),
        .flit_valid(flit_valid),

        //--- output ---
        .sop(sop),
        .eop(eop),
        .payload_out(payload_out),
        .payload_valid(payload_valid),

        //-- status ---
        .ack(ack),
        .ack_seq(ack_seq),
        .nack(nack),
        .nack_seq(nack_seq),
        .credit_return(credit_return)
    );


    initial clk = 1'b0;
    always #5 clk = ~clk;

    task delay_in_cycles(integer cycles);
        repeat(cycles) @(posedge clk);
    endtask

    task send_flit(logic [SEQ_W-1:0] seq, bit sop, bit eop, logic [PAYLOAD_W-1:0] payload, bit true_crc);
        flit_in.seq = seq;
        flit_in.sop = sop;
        flit_in.eop = eop;
        flit_in.payload = payload;
        if (true_crc) begin
            flit_in.crc = calc_crc16_f({flit_in.seq, flit_in.sop, flit_in.eop, flit_in.payload});
        end else begin
            flit_in.crc = calc_crc16_f({flit_in.seq, flit_in.sop, flit_in.eop, flit_in.payload}) << 1;
        end
        flit_valid = 1'b1;
        delay_in_cycles(1);
        flit_valid = 1'b0;
    endtask

    task wait_for_ack;
        while(!ack) @(posedge clk); // Todo: Add timeout
    endtask

    task wait_for_nack;
        while(!nack) @(posedge clk); // Todo: Add timeout
    endtask

    initial begin
        //--- init ---
        link_active = 1'b0;
        flit_in = '0;
        flit_valid = 1'b0;
        failures = 0;

        //--- reset ---
        rst_n = 1'b0;
        delay_in_cycles(5);
        rst_n = 1'b1;
        delay_in_cycles(5);

        //--- active state ---
        delay_in_cycles(1);
        link_active = 1'b1;
        delay_in_cycles(1);

        //--- Test 1: flit with correct crc ---
        $display("\n=== TEST 1: FLIT WITH CORRECT CRC ===");
        delay_in_cycles(1);
        send_flit(0, 1'b1, 1'b1, 'h22, 1);
        wait_for_ack();

        if (ack && credit_return) begin
            $display("[SECCESSFUL] Rx returns ack for correct crc.");
        end else begin
            $error("FAILED: Rx does not generate ack signal.");
            failures++;
        end

        // while (!payload_valid) @(posedge clk);
        if (payload_out != flit_in.payload) begin
            $error("FAILED: payload_out is not correct.");
        end else begin
            $display("[SECCESSFUL] Rx module gets the right payload value.");
        end

        //--- Test 2: flit with wrong crc ---
        $display("\n=== TEST 2: FLIT WITH WRONG CRC ===");
        delay_in_cycles(1);
        send_flit(1, 1'b1, 1'b1, 'h33, 0);
        wait_for_nack();

        if (nack) begin
            $display("[SECCESSFUL] Rx returns nack for wrong crc.");
        end else begin
            $error("FAILED: Rx does not generate nack signal.");
            failures++;
        end

        if (nack_seq == flit_in.seq) begin
            $display("[SECCESSFUL] nack_seq is correct.");
        end else begin
            $error("FAILED: nack_seq is not correct.");
        end

        //--- Test 3: flit with wrong seq ---
        $display("\n=== TEST 3: FLIT WITH WRONG SEQ ===");
        delay_in_cycles(1);
        send_flit(2, 1'b1, 1'b1, 'h33, 1);
        wait_for_nack();

        if (nack) begin
            $display("[SECCESSFUL] Rx returns nack for wrong seq.");
        end else begin
            $error("FAILED: Rx does not generate nack signal.");
            failures++;
        end

        if (nack_seq == 1) begin
            $display("[SECCESSFUL] nack_seq is correct.");
        end else begin
            $error("FAILED: nack_seq is not correct.");
        end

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
        $dumpfile("tb_ucie_rx.vcd");
        $dumpvars(0, tb_ucie_rx);
    end

endmodule
