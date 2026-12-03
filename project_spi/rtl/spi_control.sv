module spi_control (
  input logic        clk_i,
  input logic        rst_i,

  input logic        reset_req_i,
  input logic        start_req_i,
  input logic        cpol_i,
  input logic        cpha_i,
  input logic  [7:0] clkdiv_i,
  input logic  [7:0] master_tx_i,
  input logic  [7:0] slave_tx_i,
  input logic        core_busy_i,
  input logic        core_done_i,
  input logic  [7:0] core_master_rx_i,
  input logic  [7:0] core_slave_rx_i,

  output logic       core_srst_o,

  output logic       core_start_o,
  output logic       core_cpol_o,

  output logic       core_cpha_o,
  output logic [7:0] core_clkdiv_o,

  output logic [7:0] core_master_tx_o,
  output logic [7:0] core_slave_tx_o,

  output logic       ready_o,
  output logic       busy_o,

  output logic       done_set_o,
  output logic       done_clear_o,

  output logic       error_set_o,
  output logic       error_clear_o,

  output logic       rx_write_o,
  output logic [7:0] master_rx_o,

  output logic [7:0] slave_rx_o
);
  logic  accept_start;
  logic  core_enabled;

  assign core_srst_o   = reset_req_i;
  assign core_enabled  = ( !rst_i ) && ( !reset_req_i );
  assign busy_o        = core_enabled && ( core_start_o || core_busy_i );
  assign ready_o       = core_enabled && ( !busy_o );
  assign accept_start  = start_req_i && ready_o;
  assign done_set_o    = core_enabled && core_done_i;
  assign done_clear_o  = reset_req_i || accept_start;
  assign error_set_o   = core_enabled && start_req_i && busy_o;
  assign error_clear_o = reset_req_i;
  assign rx_write_o    = reset_req_i || done_set_o;
  assign master_rx_o   = ( reset_req_i ) ? ( 8'h00 ) : ( core_master_rx_i );
  assign slave_rx_o    = ( reset_req_i ) ? ( 8'h00 ) : ( core_slave_rx_i );

  // This stage reserves the core before launch and holds its inputs for the frame.
  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      core_start_o <= 1'b0;
    else
      core_start_o <= accept_start;

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      core_cpol_o <= 1'b0;
    else if( accept_start )
      core_cpol_o <= cpol_i;

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      core_cpha_o <= 1'b0;
    else if( accept_start )
      core_cpha_o <= cpha_i;

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      core_clkdiv_o <= 8'd3;
    else if( accept_start )
      core_clkdiv_o <= clkdiv_i;

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      core_master_tx_o <= 8'h00;
    else if( accept_start )
      core_master_tx_o <= master_tx_i;

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      core_slave_tx_o <= 8'h00;
    else if( accept_start )
      core_slave_tx_o <= slave_tx_i;
endmodule
