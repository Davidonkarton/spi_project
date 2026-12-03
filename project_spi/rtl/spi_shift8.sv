module spi_shift8 (
  input logic        clk_i,
  input logic        rst_i,
  input logic        srst_i,

  input logic        load_i,
  input logic        shift_i,
  input logic        serial_in_i,
  input logic  [7:0] parallel_in_i,

  output logic [7:0] q_o
);

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      q_o <= 0;
    else if( srst_i )
      q_o <= 0;
    else if( load_i )
      q_o <= parallel_in_i;
    else if( shift_i )
      q_o <= {q_o[6:0], serial_in_i};
endmodule
