import ucie_pkg::*;

module ucie_tx_packetizer(
    //--- Genral ---
    input logic clk,
    input logic rst_n,

    //--- status ---
    input logic link_active,

    //--- protocol layer ---
    input logic [MAX_FLITS*PAYLOAD_W-1:0] txn_payload,
    input logic [$clog2(MAX_FLITS)-1:0] txn_len,
    input logic txn_valid,
    output logic txn_ready,

    //--- chunk data ---
    output logic sop,
    output logic eop,
    output logic [PAYLOAD_W-1:0] chunk_data,
    output logic chunk_valid,

    //--- ctrl ---
    input logic ctrl_ready
);

    localparam int SHIFT_AMT = PAYLOAD_W;
    localparam logic [PAYLOAD_W-1:0] MASK = '1;

    typedef enum logic[1:0] { 
        S_PT_IDLE,
        S_PT_SOP,
        S_PT_IN_PKT,
        S_PT_EOP
    } pt_state_e;

    pt_state_e state;

    logic in_pkt_mode;

    logic [MAX_FLITS*PAYLOAD_W-1:0] payload;
    logic [$clog2(MAX_FLITS)-1:0] flit_cnt;
    logic [$clog2(MAX_FLITS)-1:0] pkt_len;


    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_PT_IDLE;
        end else begin
            if (ctrl_ready) begin
                case(state)
                    S_PT_IDLE: if (link_active && txn_valid) state <= S_PT_SOP;
                    S_PT_SOP: if (pkt_len == 'd1) state <= S_PT_IDLE; else state <= S_PT_IN_PKT;
                    S_PT_IN_PKT: if (flit_cnt == (pkt_len - 2)) state <= S_PT_EOP;
                    S_PT_EOP: state <= S_PT_IDLE;
                    default: state <= S_PT_IDLE;
                endcase
            end
        end
    end


    assign in_pkt_mode = (state != S_PT_IDLE);


    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            flit_cnt <= '0;
        end else if (ctrl_ready) begin
            if (in_pkt_mode) begin
                flit_cnt <= flit_cnt + 1;
            end else begin
                flit_cnt <= '0;
            end
        end
    end


    assign sop = (state == S_PT_SOP);
    assign eop = (state == S_PT_SOP && pkt_len == 'd1) || (state == S_PT_EOP);


    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            payload <= '0;
            pkt_len <= '0;
        end else if (link_active && txn_valid && (state == S_PT_IDLE)) begin
            payload <= txn_payload;
            pkt_len <= txn_len;
        end
    end

    
    assign chunk_data = (payload >> (flit_cnt * SHIFT_AMT)) & MASK;
    assign chunk_valid = in_pkt_mode && ctrl_ready;


    assign txn_ready = ctrl_ready && (state == S_PT_EOP || (state == S_PT_SOP && txn_len == 'd1));


    //--- SVA ---
    
    property p_txn_ready;
        @(posedge clk) disable iff (!rst_n)
        txn_ready |-> ctrl_ready;
    endproperty

    property p_sop;
        @(posedge clk or negedge rst_n)
        sop |-> (state == S_PT_SOP);
    endproperty

    property p_no_silent_sop;
        @(posedge clk) disable iff (!rst_n)
        (state == S_PT_SOP) |-> sop;
    endproperty

    property p_eop;
        @(posedge clk or negedge rst_n)
        eop |-> ((state == S_PT_EOP) || (state == S_PT_SOP && pkt_len == 'd1));
    endproperty

    property p_no_silent_eop;
        @(posedge clk) disable iff (!rst_n)
        (state == S_PT_EOP && (state == S_PT_SOP && pkt_len == 'd1)) |-> eop;
    endproperty

    property p_single_flit;
        @(posedge clk or negedge rst_n)
        (sop && eop) |-> (txn_len == 'd1); // Todo: txn_len or pkt_len? Ofcourse, txn_payload, txn_len and txn_valid must be stable until txn_ready.
    endproperty

    a_txn_ready: assert property(p_txn_ready)
        else $error("txn_ready is high while ctrl is not ready.");

    a_sop: assert property(p_sop)
        else $error("sop must be one for the first flit.");
    
    a_no_silent_sop: assert property(p_no_silent_sop)
        else $error("sop id not high for the first flit.");
    
    a_eop: assert property(p_eop)
        else $error("eop must be one for the last flit.");

    a_no_silent_eop: assert property(p_no_silent_eop)
        else $error("eop is not high for the last flit.");

    a_single_flit: assert property(p_single_flit)
        else $error("sop and eop must be one for the single flit.");

endmodule
