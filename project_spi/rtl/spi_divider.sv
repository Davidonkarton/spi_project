module spi_divider (
  input logic        clk_i,
  input logic        rst_i,
  input logic        srst_i,

  input logic        enable_i,
  input logic  [7:0] limit_i,

  output logic       tick_o
);
  logic [7:0] count;
  assign tick_o = enable_i && ( count == limit_i );

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      count <= 0;
    else if( srst_i )
      count <= 0;
    else if( ( !enable_i ) || tick_o )
      count <= 0;
    else
      count <= count + 1'b1;
endmodule
