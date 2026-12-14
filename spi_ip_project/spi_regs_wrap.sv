module spi_regs_wrap (
  input  logic        i_clk,
  input  logic        i_rst,

  avalon_mm_intf.agent io_avalon,

  output logic        o_reset_req,
  output logic        o_start_req,

  output logic        o_cpol,
  output logic        o_cpha,
  output logic [7:0]  o_clkdiv,
  output logic [7:0]  o_master_tx,
  output logic [7:0]  o_slave_tx,

  output logic        o_done,
  output logic        o_start_rejected,

  input  logic        i_ready,
  input  logic        i_busy,
  input  logic        i_done_set,
  input  logic        i_done_clear,
  input  logic        i_error_set,
  input  logic        i_error_clear,

  input  logic        i_rx_write,
  input  logic [7:0]  i_master_rx,
  input  logic [7:0]  i_slave_rx
);
  spi_regs_pkg::spi_regs__in_t hwif_in;
  spi_regs_pkg::spi_regs__out_t hwif_out;

  assign hwif_in.STATUS.ready.next          = i_ready;
  assign hwif_in.STATUS.busy.next           = i_busy;
  assign hwif_in.STATUS.done.hwset          = i_done_set;
  assign hwif_in.STATUS.done.hwclr          = i_done_clear;

  assign hwif_in.ERROR.start_rejected.hwset = i_error_set;
  assign hwif_in.ERROR.start_rejected.hwclr = i_error_clear;

  assign hwif_in.RXDATA.master_rx.next      = i_master_rx;
  assign hwif_in.RXDATA.slave_rx.next       = i_slave_rx;
  assign hwif_in.RXDATA.master_rx.we        = i_rx_write;
  assign hwif_in.RXDATA.slave_rx.we         = i_rx_write;

  assign o_reset_req      = hwif_out.RESET.pulse.value;
  assign o_start_req      = hwif_out.START.pulse.value;
  assign o_cpol           = hwif_out.CONFIG.cpol.value;
  assign o_cpha           = hwif_out.CONFIG.cpha.value;
  assign o_clkdiv         = hwif_out.CONFIG.clkdiv.value;
  assign o_master_tx      = hwif_out.TXDATA.master_tx.value;
  assign o_slave_tx       = hwif_out.TXDATA.slave_tx.value;
  assign o_done           = hwif_out.STATUS.done.value;
  assign o_start_rejected = hwif_out.ERROR.start_rejected.value;

  spi_regs regs (
    .i_clk     ( i_clk        ),
    .i_rst     ( i_rst        ),

    .io_avalon ( io_avalon ),

    .i_hwif    ( hwif_in      ),
    .o_hwif    ( hwif_out     )
  );
endmodule
