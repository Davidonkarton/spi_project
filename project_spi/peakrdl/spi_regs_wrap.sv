module spi_regs_wrap (
  input logic         clk_i,
  input logic         rst_i,

  input logic         read_i,
  input logic         write_i,
  input logic  [31:0] address_i,
  input logic  [31:0] writedata_i,
  input logic  [3:0]  byteenable_i,

  output logic        waitrequest_o,
  output logic        readdatavalid_o,

  output logic        writeresponsevalid_o,
  output logic [31:0] readdata_o,

  output logic [1:0]  response_o,

  output logic        reset_req_o,

  output logic        start_req_o,
  output logic        cpol_o,

  output logic        cpha_o,
  output logic [7:0]  clkdiv_o,

  output logic [7:0]  master_tx_o,
  output logic [7:0]  slave_tx_o,

  output logic        done_o,
  output logic        start_rejected_o,
  input logic         ready_i,
  input logic         busy_i,
  input logic         done_set_i,
  input logic         done_clear_i,
  input logic         error_set_i,
  input logic         error_clear_i,
  input logic         rx_write_i,
  input logic  [7:0]  master_rx_i,
  input logic  [7:0]  slave_rx_i
);
  spi_regs_pkg::spi_regs__in_t hwif_in;
  spi_regs_pkg::spi_regs__out_t hwif_out;

  assign hwif_in.STATUS.ready.next          = ready_i;
  assign hwif_in.STATUS.busy.next           = busy_i;
  assign hwif_in.STATUS.done.hwset          = done_set_i;
  assign hwif_in.STATUS.done.hwclr          = done_clear_i;
  assign hwif_in.ERROR.start_rejected.hwset = error_set_i;
  assign hwif_in.ERROR.start_rejected.hwclr = error_clear_i;
  assign hwif_in.RXDATA.master_rx.next      = master_rx_i;
  assign hwif_in.RXDATA.slave_rx.next       = slave_rx_i;
  assign hwif_in.RXDATA.master_rx.we        = rx_write_i;
  assign hwif_in.RXDATA.slave_rx.we         = rx_write_i;

  assign reset_req_o      = hwif_out.RESET.pulse.value;
  assign start_req_o      = hwif_out.START.pulse.value;
  assign cpol_o           = hwif_out.CONFIG.cpol.value;
  assign cpha_o           = hwif_out.CONFIG.cpha.value;
  assign clkdiv_o         = hwif_out.CONFIG.clkdiv.value;
  assign master_tx_o      = hwif_out.TXDATA.master_tx.value;
  assign slave_tx_o       = hwif_out.TXDATA.slave_tx.value;
  assign done_o           = hwif_out.STATUS.done.value;
  assign start_rejected_o = hwif_out.ERROR.start_rejected.value;

  avalon_mm_intf avalon();
  spi_avalon_host_wiring wiring (
    .avalon               ( avalon.host ),
    .read_i               ( read_i ),
    .write_i              ( write_i ),
    .address_i            ( address_i ),
    .writedata_i          ( writedata_i ),
    .byteenable_i         ( byteenable_i ),
    .waitrequest_o        ( waitrequest_o ),
    .readdatavalid_o      ( readdatavalid_o ),
    .writeresponsevalid_o ( writeresponsevalid_o ),
    .readdata_o           ( readdata_o ),
    .response_o           ( response_o )
  );
  spi_regs regs (
    .clk      ( clk_i ),
    .arst     ( rst_i ),
    .avalon   ( avalon.agent ),
    .hwif_in  ( hwif_in ),
    .hwif_out ( hwif_out )
  );
endmodule
