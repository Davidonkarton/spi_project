module spi_control (
  input  logic       i_clk,
  input  logic       i_rst,

  input  logic       i_reset_req,
  input  logic       i_start_req,

  input  logic       i_cpol,
  input  logic       i_cpha,
  input  logic [7:0] i_clkdiv,
  input  logic [7:0] i_master_tx,
  input  logic [7:0] i_slave_tx,

  input  logic       i_core_busy,
  input  logic       i_core_done,
  input  logic [7:0] i_core_master_rx,
  input  logic [7:0] i_core_slave_rx,

  output logic       o_core_srst,
  output logic       o_core_start,

  output logic       o_core_cpol,
  output logic       o_core_cpha,
  output logic [7:0] o_core_clkdiv,
  output logic [7:0] o_core_master_tx,
  output logic [7:0] o_core_slave_tx,

  output logic       o_ready,
  output logic       o_busy,

  output logic       o_done_set,
  output logic       o_done_clear,

  output logic       o_error_set,
  output logic       o_error_clear,

  output logic       o_rx_write,
  output logic [7:0] o_master_rx,
  output logic [7:0] o_slave_rx
);
  logic accept_start;
  logic core_enabled;

  assign o_core_srst   = i_reset_req;
  assign core_enabled  = ( !i_rst ) && ( !i_reset_req );
  assign o_busy        = core_enabled && ( o_core_start || i_core_busy );
  assign o_ready       = core_enabled && ( !o_busy );
  assign accept_start  = i_start_req && o_ready;

  assign o_done_set    = core_enabled && i_core_done;
  assign o_done_clear  = i_reset_req || accept_start;

  assign o_error_set   = core_enabled && i_start_req && o_busy;
  assign o_error_clear = i_reset_req;

  assign o_rx_write    = i_reset_req || o_done_set;
  assign o_master_rx   = ( i_reset_req ) ? ( 8'h00 ) : ( i_core_master_rx );
  assign o_slave_rx    = ( i_reset_req ) ? ( 8'h00 ) : ( i_core_slave_rx );

  // This stage reserves the core before launch and holds its inputs for the frame.
  always_ff @( posedge i_clk or posedge i_rst )
    if( i_rst )
      o_core_start <= 1'b0;
    else
      o_core_start <= accept_start;

  always_ff @( posedge i_clk or posedge i_rst )
    if( i_rst )
      o_core_cpol <= 1'b0;
    else if( accept_start )
      o_core_cpol <= i_cpol;

  always_ff @( posedge i_clk or posedge i_rst )
    if( i_rst )
      o_core_cpha <= 1'b0;
    else if( accept_start )
      o_core_cpha <= i_cpha;

  always_ff @( posedge i_clk or posedge i_rst )
    if( i_rst )
      o_core_clkdiv <= 8'd3;
    else if( accept_start )
      o_core_clkdiv <= i_clkdiv;

  always_ff @( posedge i_clk or posedge i_rst )
    if( i_rst )
      o_core_master_tx <= 8'h00;
    else if( accept_start )
      o_core_master_tx <= i_master_tx;

  always_ff @( posedge i_clk or posedge i_rst )
    if( i_rst )
      o_core_slave_tx <= 8'h00;
    else if( accept_start )
      o_core_slave_tx <= i_slave_tx;
endmodule
