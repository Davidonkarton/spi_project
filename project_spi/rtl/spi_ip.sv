module spi_ip (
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
  output logic        ready_o,

  output logic        busy_o,
  output logic        done_o,

  output logic        irq_o
);
  logic       reset_req, start_req, cpol, cpha, start_rejected;
  logic       done_set, done_clear, error_set, error_clear, rx_write;
  logic       core_srst, core_start, core_cpol, core_cpha, core_busy, core_done;
  logic [7:0] clkdiv, master_tx, slave_tx, master_rx, slave_rx;
  logic [7:0] core_clkdiv, core_master_tx, core_slave_tx, core_master_rx, core_slave_rx;

  spi_regs_wrap register_space (
    .clk_i                ( clk_i ),
    .rst_i                ( rst_i ),
    .read_i               ( read_i ),
    .write_i              ( write_i ),
    .address_i            ( address_i ),
    .writedata_i          ( writedata_i ),
    .byteenable_i         ( byteenable_i ),
    .waitrequest_o        ( waitrequest_o ),
    .readdatavalid_o      ( readdatavalid_o ),
    .writeresponsevalid_o ( writeresponsevalid_o ),
    .readdata_o           ( readdata_o ),
    .response_o           ( response_o ),
    .reset_req_o          ( reset_req ),
    .start_req_o          ( start_req ),
    .cpol_o               ( cpol ),
    .cpha_o               ( cpha ),
    .clkdiv_o             ( clkdiv ),
    .master_tx_o          ( master_tx ),
    .slave_tx_o           ( slave_tx ),
    .done_o               ( done_o ),
    .start_rejected_o     ( start_rejected ),
    .ready_i              ( ready_o ),
    .busy_i               ( busy_o ),
    .done_set_i           ( done_set ),
    .done_clear_i         ( done_clear ),
    .error_set_i          ( error_set ),
    .error_clear_i        ( error_clear ),
    .rx_write_i           ( rx_write ),
    .master_rx_i          ( master_rx ),
    .slave_rx_i           ( slave_rx )
  );

  spi_control control (
    .clk_i            ( clk_i ),
    .rst_i            ( rst_i ),
    .reset_req_i      ( reset_req ),
    .start_req_i      ( start_req ),
    .cpol_i           ( cpol ),
    .cpha_i           ( cpha ),
    .clkdiv_i         ( clkdiv ),
    .master_tx_i      ( master_tx ),
    .slave_tx_i       ( slave_tx ),
    .core_busy_i      ( core_busy ),
    .core_done_i      ( core_done ),
    .core_master_rx_i ( core_master_rx ),
    .core_slave_rx_i  ( core_slave_rx ),
    .core_srst_o      ( core_srst ),
    .core_start_o     ( core_start ),
    .core_cpol_o      ( core_cpol ),
    .core_cpha_o      ( core_cpha ),
    .core_clkdiv_o    ( core_clkdiv ),
    .core_master_tx_o ( core_master_tx ),
    .core_slave_tx_o  ( core_slave_tx ),
    .ready_o          ( ready_o ),
    .busy_o           ( busy_o ),
    .done_set_o       ( done_set ),
    .done_clear_o     ( done_clear ),
    .error_set_o      ( error_set ),
    .error_clear_o    ( error_clear ),
    .rx_write_o       ( rx_write ),
    .master_rx_o      ( master_rx ),
    .slave_rx_o       ( slave_rx )
  );

  spi_core core (
    .clk_i         ( clk_i ),
    .rst_i         ( rst_i ),
    .srst_i        ( core_srst ),
    .start_i       ( core_start ),
    .cpol_i        ( core_cpol ),
    .cpha_i        ( core_cpha ),
    .clkdiv_i      ( core_clkdiv ),
    .master_tx_i   ( core_master_tx ),
    .slave_tx_i    ( core_slave_tx ),
    .busy_o        ( core_busy ),
    .done_o        ( core_done ),
    .slave_valid_o (),
    .master_rx_o   ( core_master_rx ),
    .slave_rx_o    ( core_slave_rx )
  );

  assign irq_o = done_o || start_rejected;
endmodule
