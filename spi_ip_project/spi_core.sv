module spi_core (
  input  logic       i_clk,
  input  logic       i_rst,
  input  logic       i_srst,

  input  logic       i_start,
  input  logic       i_cpol,
  input  logic       i_cpha,
  input  logic [7:0] i_clkdiv,
  input  logic [7:0] i_master_tx,
  input  logic [7:0] i_slave_tx,

  output logic       o_busy,
  output logic       o_done,

  output logic       o_slave_valid,
  output logic [7:0] o_master_rx,

  output logic [7:0] o_slave_rx
);
  logic       ss_n, sclk, mosi, miso;
  logic [1:0] mode;

  always_ff @( posedge i_clk or posedge i_rst )
    if( i_rst )
      mode <= 0;
    else if( i_srst )
      mode <= 0;
    else if( i_start && ( !o_busy ) )
      mode <= {i_cpol, i_cpha};

  spi_master master (
    .i_clk     ( i_clk       ),
    .i_rst     ( i_rst       ),
    .i_srst    ( i_srst      ),

    .i_start   ( i_start     ),
    .i_cpol    ( i_cpol      ),
    .i_cpha    ( i_cpha      ),
    .i_miso    ( miso        ),
    .i_clkdiv  ( i_clkdiv    ),
    .i_tx_data ( i_master_tx ),

    .o_ss_n    ( ss_n        ),
    .o_sclk    ( sclk        ),

    .o_mosi    ( mosi        ),
    .o_busy    ( o_busy      ),

    .o_done    ( o_done      ),
    .o_rx_data ( o_master_rx )
  );

  spi_slave slave (
    .i_clk      ( i_clk         ),
    .i_rst      ( i_rst         ),
    .i_srst     ( i_srst        ),

    .i_ss_n     ( ss_n          ),
    .i_sclk     ( sclk          ),
    .i_cpol     ( mode[1]       ),
    .i_cpha     ( mode[0]       ),
    .i_mosi     ( mosi          ),
    .i_tx_data  ( i_slave_tx    ),

    .o_miso     ( miso          ),
    .o_rx_valid ( o_slave_valid ),

    .o_rx_data  ( o_slave_rx    )
  );
endmodule
