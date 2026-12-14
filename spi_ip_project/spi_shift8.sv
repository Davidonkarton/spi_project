module spi_shift8 (
  input  logic       i_clk,
  input  logic       i_rst,
  input  logic       i_srst,

  input  logic       i_load,
  input  logic       i_shift,
  input  logic       i_serial_in,
  input  logic [7:0] i_parallel_in,

  output logic [7:0] o_q
);

  always_ff @( posedge i_clk or posedge i_rst )
    if( i_rst )
      o_q <= 0;
    else if( i_srst )
      o_q <= 0;
    else if( i_load )
      o_q <= i_parallel_in;
    else if( i_shift )
      o_q <= {o_q[6:0], i_serial_in};
endmodule
