module spi_core (
  input logic        clk_i,
  input logic        rst_i,
  input logic        srst_i,

  input logic        start_i,
  input logic        cpol_i,
  input logic        cpha_i,
  input logic  [7:0] clkdiv_i,
  input logic  [7:0] master_tx_i,
  input logic  [7:0] slave_tx_i,

  output logic       busy_o,
  output logic       done_o,

  output logic       slave_valid_o,
  output logic [7:0] master_rx_o,

  output logic [7:0] slave_rx_o
);
  logic       ss_n, sclk, mosi, miso;
  logic [1:0] mode;

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      mode <= 0;
    else if( srst_i )
      mode <= 0;
    else if( start_i && ( !busy_o ) )
      mode <= {cpol_i, cpha_i};

  spi_master master (
    .clk_i     ( clk_i ),
    .rst_i     ( rst_i ),
    .srst_i    ( srst_i ),
    .start_i   ( start_i ),
    .cpol_i    ( cpol_i ),
    .cpha_i    ( cpha_i ),
    .miso_i    ( miso ),
    .clkdiv_i  ( clkdiv_i ),
    .tx_data_i ( master_tx_i ),
    .ss_n_o    ( ss_n ),
    .sclk_o    ( sclk ),
    .mosi_o    ( mosi ),
    .busy_o    ( busy_o ),
    .done_o    ( done_o ),
    .rx_data_o ( master_rx_o )
  );
  spi_slave slave (
    .clk_i      ( clk_i ),
    .rst_i      ( rst_i ),
    .srst_i     ( srst_i ),
    .ss_n_i     ( ss_n ),
    .sclk_i     ( sclk ),
    .cpol_i     ( mode[1] ),
    .cpha_i     ( mode[0] ),
    .mosi_i     ( mosi ),
    .tx_data_i  ( slave_tx_i ),
    .miso_o     ( miso ),
    .rx_valid_o ( slave_valid_o ),
    .rx_data_o  ( slave_rx_o )
  );
endmodule
