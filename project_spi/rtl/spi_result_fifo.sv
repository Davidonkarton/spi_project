module spi_result_fifo (
  input logic         clk_i,
  input logic         rst_i,

  input logic         clear_i,
  input logic         push_i,
  input logic         pop_i,
  input logic  [15:0] data_in_i,

  output logic [15:0] data_out_o,
  output logic        empty_o,

  output logic        full_o,
  output logic [5:0]  count_o
);
  logic [15:0] memory [0:31];
  logic [4:0]  wr_ptr, rd_ptr;
  logic        read_en;
  assign read_en = pop_i && ( !empty_o ) && ( !clear_i );
  logic write_en;
  assign write_en = push_i && ( ( !full_o ) || read_en ) && ( !clear_i );

  assign empty_o    = ( count_o == 0 );
  assign full_o     = ( count_o == 32 );
  assign data_out_o = ( empty_o ) ? ( 16'b0 ) : ( memory[rd_ptr] );

  // Pointer and count reset invalidate the stored words.
  always_ff @( posedge clk_i )
    if( write_en )
      memory[wr_ptr] <= data_in_i;

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      wr_ptr <= 0;
    else if( clear_i )
      wr_ptr <= 0;
    else if( write_en )
      wr_ptr <= wr_ptr + 1'b1;

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      rd_ptr <= 0;
    else if( clear_i )
      rd_ptr <= 0;
    else if( read_en )
      rd_ptr <= rd_ptr + 1'b1;

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      count_o <= 0;
    else if( clear_i )
      count_o <= 0;
    else begin
      case( {write_en, read_en} )
        2'b10: count_o <= count_o + 1'b1;
        2'b01: count_o <= count_o - 1'b1;
        default: count_o <= count_o;
      endcase
    end
endmodule
