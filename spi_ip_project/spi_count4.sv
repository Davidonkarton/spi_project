module spi_count4 (
  input  logic       i_clk,
  input  logic       i_rst,
  input  logic       i_srst,

  input  logic       i_clear,
  input  logic       i_advance,

  output logic [3:0] o_q
);

  always_ff @( posedge i_clk or posedge i_rst )
    if( i_rst )
      o_q <= 0;
    else if( i_srst )
      o_q <= 0;
    else if( i_clear )
      o_q <= 0;
    else if( i_advance )
      o_q <= o_q + 1'b1;
endmodule
