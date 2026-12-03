module spi_edge #( parameter RESET_LEVEL = 1'b0 ) (
  input logic   clk_i,
  input logic   rst_i,
  input logic   srst_i,

  input logic   pin_i,

  output logic  level_o,
  output logic  rise_o,

  output logic  fall_o
);
  logic first, previous;

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      first <= RESET_LEVEL;
    else if( srst_i )
      first <= RESET_LEVEL;
    else
      first <= pin_i;

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      level_o <= RESET_LEVEL;
    else if( srst_i )
      level_o <= RESET_LEVEL;
    else
      level_o <= first;

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      previous <= RESET_LEVEL;
    else if( srst_i )
      previous <= RESET_LEVEL;
    else
      previous <= level_o;
  assign rise_o = level_o && ( !previous );
  assign fall_o = ( !level_o ) && previous;
endmodule
