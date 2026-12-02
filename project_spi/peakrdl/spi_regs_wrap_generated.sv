module spi_regs_wrap (
    input logic clk, arst_n,
    input logic read, write,
    input logic [31:0] address, writedata,
    input logic [3:0] byteenable,
    output logic waitrequest, readdatavalid, writeresponsevalid,
    output logic [31:0] readdata,
    output logic [1:0] response,

    output logic reset_req, start_req, cpol, cpha,
    output logic [7:0] clkdiv, master_tx, slave_tx,
    output logic done, start_rejected,
    input logic ready, busy, done_set, done_clear, error_set, error_clear,
    input logic rx_write,
    input logic [7:0] master_rx, slave_rx
);
    spi_regs_pkg::spi_regs__in_t hwif_in;
    spi_regs_pkg::spi_regs__out_t hwif_out;

    assign hwif_in.STATUS.ready.next = ready;
    assign hwif_in.STATUS.busy.next = busy;
    assign hwif_in.STATUS.done.hwset = done_set;
    assign hwif_in.STATUS.done.hwclr = done_clear;
    assign hwif_in.ERROR.start_rejected.hwset = error_set;
    assign hwif_in.ERROR.start_rejected.hwclr = error_clear;
    assign hwif_in.RXDATA.master_rx.next = master_rx;
    assign hwif_in.RXDATA.slave_rx.next = slave_rx;
    assign hwif_in.RXDATA.master_rx.we = rx_write;
    assign hwif_in.RXDATA.slave_rx.we = rx_write;

    assign reset_req = hwif_out.RESET.pulse.value;
    assign start_req = hwif_out.START.pulse.value;
    assign cpol = hwif_out.CONFIG.cpol.value;
    assign cpha = hwif_out.CONFIG.cpha.value;
    assign clkdiv = hwif_out.CONFIG.clkdiv.value;
    assign master_tx = hwif_out.TXDATA.master_tx.value;
    assign slave_tx = hwif_out.TXDATA.slave_tx.value;
    assign done = hwif_out.STATUS.done.value;
    assign start_rejected = hwif_out.ERROR.start_rejected.value;

    avalon_mm_intf avalon();
    spi_avalon_host_wiring wiring (
        .avalon(avalon.host), .read, .write, .address, .writedata, .byteenable,
        .waitrequest, .readdatavalid, .writeresponsevalid, .readdata, .response
    );
    spi_regs regs (.clk, .arst_n, .avalon(avalon.agent), .hwif_in, .hwif_out);
endmodule


module spi_avalon_host_wiring (
    avalon_mm_intf.host avalon,
    input logic read, write,
    input logic [31:0] address, writedata,
    input logic [3:0] byteenable,
    output logic waitrequest, readdatavalid, writeresponsevalid,
    output logic [31:0] readdata,
    output logic [1:0] response
);
    assign avalon.read = read;
    assign avalon.write = write;
    assign avalon.address = address;
    assign avalon.writedata = writedata;
    assign avalon.byteenable = byteenable;
    assign waitrequest = avalon.waitrequest;
    assign readdatavalid = avalon.readdatavalid;
    assign writeresponsevalid = avalon.writeresponsevalid;
    assign readdata = avalon.readdata;
    assign response = avalon.response;

endmodule
