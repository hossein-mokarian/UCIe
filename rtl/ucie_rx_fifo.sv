
import ucie_pkg::*;

module ucie_rx_fifo #(
    parameter int FIFO_D = CREDIT_INIT
)(
    //--- General ---
    input logic clk,
    input logic rst_n,

    //--- write ---
    input logic [2+PAYLOAD_W-1:0] w_data,
    input logic push,

    //--- read ---
    input logic pop,
    output logic [2+PAYLOAD_W-1:0] r_data,

    //--- status ---
    output logic full,
    output logic empty
);

    logic [2+PAYLOAD_W-1:0] mem[FIFO_D];
    logic [$clog2(FIFO_D)-1:0] r_ptr;
    logic [$clog2(FIFO_D)-1:0] w_ptr;
    logic [$clog2(FIFO_D)-1:0] cnt;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (int i = 0; i < FIFO_D; i++) begin
                mem[i] <= '0;
            end
            w_ptr <= '0;
        end else if (w_ptr == CREDIT_INIT - 1) begin
            mem[w_ptr] <= w_data;
            w_ptr <= '0;
        end else if (push && !full) begin
            mem[w_ptr] <= w_data;
            w_ptr <= w_ptr + 1'b1;
        end
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            r_ptr <= '0;
        end else if (r_ptr == CREDIT_INIT - 1) begin
            r_ptr <= '0;
        end else if (pop && !empty) begin
            r_ptr <= r_ptr + 1'b1;
        end
    end

    assign r_data = mem[r_ptr];

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt <= '0;
        end else if (push || pop) begin
            cnt <= cnt + ((push && !full) ? 1'b1 : 1'b0) - ((pop && !empty) ? 1'b1 : 1'b0);
        end
    end

    assign empty = (cnt == '0);
    assign full = (cnt == FIFO_D - 1);

endmodule
