module spi_divider (
  input  logic       i_clk,
  input  logic       i_rst,
  input  logic       i_srst,

  input  logic       i_enable,
  input  logic [7:0] i_limit,

  output logic       o_tick
);
  logic [7:0] count;
  assign o_tick = i_enable && ( count == i_limit );

  always_ff @( posedge i_clk or posedge i_rst )
    if( i_rst )
      count <= 0;
    else if( i_srst )
      count <= 0;
    else if( ( !i_enable ) || o_tick )
      count <= 0;
    else
      count <= count + 1'b1;
endmodule
