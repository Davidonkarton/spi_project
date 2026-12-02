module spi_ip (
    input logic i_clk, i_arstn,
    input logic i_read, i_write,
    input logic [31:0] i_address, i_writedata,
    input logic [3:0] i_byteenable,
    output logic o_waitrequest, o_readdatavalid, o_writeresponsevalid,
    output logic [31:0] o_readdata,
    output logic [1:0] o_response,
    output logic o_ready, o_busy, o_done, o_irq
);
    logic reset_req, start_req, cpol, cpha, start_rejected;
    logic done_set, done_clear, error_set, error_clear, rx_write;
    logic core_reset_n, core_start, core_cpol, core_cpha, core_busy, core_done;
    logic [7:0] clkdiv, master_tx, slave_tx, master_rx, slave_rx;
    logic [7:0] core_clkdiv, core_master_tx, core_slave_tx, core_master_rx, core_slave_rx;

    spi_regs_wrap register_space (
        .clk(i_clk), .arst_n(i_arstn), .read(i_read), .write(i_write),
        .address(i_address), .writedata(i_writedata), .byteenable(i_byteenable),
        .waitrequest(o_waitrequest), .readdatavalid(o_readdatavalid),
        .writeresponsevalid(o_writeresponsevalid), .readdata(o_readdata),
        .response(o_response),
        .reset_req, .start_req, .cpol, .cpha, .clkdiv, .master_tx, .slave_tx,
        .done(o_done), .start_rejected, .ready(o_ready), .busy(o_busy),
        .done_set, .done_clear, .error_set, .error_clear, .rx_write, .master_rx, .slave_rx
    );

    spi_control control (
        .clk(i_clk), .arst_n(i_arstn), .reset_req, .start_req,
        .cpol, .cpha, .clkdiv, .master_tx, .slave_tx,
        .core_busy, .core_done, .core_master_rx, .core_slave_rx,
        .core_reset_n, .core_start, .core_cpol, .core_cpha,
        .core_clkdiv, .core_master_tx, .core_slave_tx, .ready(o_ready), .busy(o_busy),
        .done_set, .done_clear, .error_set, .error_clear, .rx_write, .master_rx, .slave_rx
    );

    spi_core core (
        .i_clk, .i_arstn(core_reset_n), .i_start(core_start),
        .i_cpol(core_cpol), .i_cpha(core_cpha), .i_clkdiv(core_clkdiv),
        .i_master_tx(core_master_tx), .i_slave_tx(core_slave_tx),
        .o_busy(core_busy), .o_done(core_done), .o_slave_valid(),
        .o_master_rx(core_master_rx), .o_slave_rx(core_slave_rx)
    );

    assign o_irq = o_done || start_rejected;
endmodule
