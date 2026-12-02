module spi_control (
    input logic clk, arst_n, reset_req, start_req,
    input logic cpol, cpha,
    input logic [7:0] clkdiv, master_tx, slave_tx,
    input logic core_busy, core_done,
    input logic [7:0] core_master_rx, core_slave_rx,

    output logic core_reset_n, core_start, core_cpol, core_cpha,
    output logic [7:0] core_clkdiv, core_master_tx, core_slave_tx,
    output logic ready, busy, done_set, done_clear, error_set, error_clear,
    output logic rx_write,
    output logic [7:0] master_rx, slave_rx
);
    logic accept_start;

    assign core_reset_n = arst_n && !reset_req;
    assign busy = core_reset_n && (core_start || core_busy);
    assign ready = core_reset_n && !busy;
    assign accept_start = start_req && ready;
    assign done_set = core_reset_n && core_done;
    assign done_clear = reset_req || accept_start;
    assign error_set = core_reset_n && start_req && busy;
    assign error_clear = reset_req;
    assign rx_write = reset_req || done_set;
    assign master_rx = reset_req ? 8'h00 : core_master_rx;
    assign slave_rx = reset_req ? 8'h00 : core_slave_rx;

    // This stage reserves the core before launch and holds its inputs for the frame.
    always_ff @(posedge clk or negedge arst_n)
        if (!arst_n) core_start <= 1'b0;
        else core_start <= accept_start;
    always_ff @(posedge clk or negedge arst_n)
        if (!arst_n) core_cpol <= 1'b0;
        else if (accept_start) core_cpol <= cpol;
    always_ff @(posedge clk or negedge arst_n)
        if (!arst_n) core_cpha <= 1'b0;
        else if (accept_start) core_cpha <= cpha;
    always_ff @(posedge clk or negedge arst_n)
        if (!arst_n) core_clkdiv <= 8'd3;
        else if (accept_start) core_clkdiv <= clkdiv;
    always_ff @(posedge clk or negedge arst_n)
        if (!arst_n) core_master_tx <= 8'h00;
        else if (accept_start) core_master_tx <= master_tx;
    always_ff @(posedge clk or negedge arst_n)
        if (!arst_n) core_slave_tx <= 8'h00;
        else if (accept_start) core_slave_tx <= slave_tx;
endmodule
