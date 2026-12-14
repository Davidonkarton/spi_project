module spi_edge #(
  parameter RESET_LEVEL = 1'b0
)(
  input  logic i_clk,
  input  logic i_rst,
  input  logic i_srst,

  input  logic i_pin,

  output logic o_level,
  output logic o_rise,
  output logic o_fall
);
  logic first;
  logic previous;

  always_ff @( posedge i_clk or posedge i_rst )
    if( i_rst )
      first <= RESET_LEVEL;
    else if( i_srst )
      first <= RESET_LEVEL;
    else
      first <= i_pin;

  always_ff @( posedge i_clk or posedge i_rst )
    if( i_rst )
      o_level <= RESET_LEVEL;
    else if( i_srst )
      o_level <= RESET_LEVEL;
    else
      o_level <= first;

  always_ff @( posedge i_clk or posedge i_rst )
    if( i_rst )
      previous <= RESET_LEVEL;
    else if( i_srst )
      previous <= RESET_LEVEL;
    else
      previous <= o_level;

  assign o_rise = o_level && ( !previous );
  assign o_fall = ( !o_level ) && previous;
endmodule
