module spi_count4 (
  input logic        clk_i,
  input logic        rst_i,
  input logic        srst_i,

  input logic        clear_i,
  input logic        advance_i,

  output logic [3:0] q_o
);

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      q_o <= 0;
    else if( srst_i )
      q_o <= 0;
    else if( clear_i )
      q_o <= 0;
    else if( advance_i )
      q_o <= q_o + 1'b1;
endmodule
