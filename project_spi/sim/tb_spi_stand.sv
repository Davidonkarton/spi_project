`timescale 1ns/1ps
module tb_spi_stand;
  logic        clk = 0, rst = 1, button1_n = 1, pop = 0;
  wire        busy, done, error, empty;
  wire [15:0] data;
  wire [5:0]  count;
  logic [15:0] expected [0:31];

  spi_stand stand (
    .clk_i        ( clk ),
    .rst_i        ( rst ),
    .button1_n_i  ( button1_n ),
    .fifo_pop_i   ( pop ),
    .busy_o       ( busy ),
    .fifo_empty_o ( empty ),
    .done_o       ( done ),
    .error_o      ( error ),
    .fifo_data_o  ( data ),
    .fifo_count_o ( count )
  );
  always #5 clk = !clk;

  task automatic press;
    @( negedge clk );
    button1_n = 0;
    repeat( 8 ) @( negedge clk );
    button1_n = 1;
  endtask

  task automatic check_fifo;
    wait( done );
    @( negedge clk );
    if( busy || error || empty || ( count != 32 ) )
      $fatal(1,"Bad completion: busy=%b error=%b empty=%b count=%0d",busy,error,empty,count);
    for( int i = 0; i<32; i++ ) begin
      if( data !== expected[i] || int'( count ) != 32-i )
        $fatal(1,"Index %0d: got %h expected %h (count %d)",i,data,expected[i],count);
      if( i<4 )
        $display("PASS FIFO[%0d] = %h",i,data);
      pop = 1;
      @( negedge clk );
    end
    pop = 0;
    if( ( !empty ) || ( count != 0 ) || ( data != 0 ) )
      $fatal(1,"FIFO did not drain");
  endtask

  initial begin
    $dumpfile("spi_stand.vcd");
    $dumpvars( 0,tb_spi_stand );
    $readmemh("expected.hex",expected);
    repeat( 3 ) @( negedge clk );
    rst = 0;
    press();
    wait( busy );
    press(); // A second button edge while busy must not restart the run.
    check_fifo();
    $display("PASS first run: 32 frames, all four SPI modes, IRQ and FIFO order");
    press();
    check_fifo();
    $display("PASS second run: FIFO pointers wrap correctly");
    press();
    wait( busy );
    repeat( 100 ) @( negedge clk );
    rst = 1;
    repeat( 3 ) @( negedge clk );
    if( busy || done || error || ( !empty ) || ( count != 0 ) )
      $fatal(1,"Reset failed");
    rst = 0;
    press();
    check_fifo();
    $display("PASS restart after asynchronous reset");
    $display("PASS all laboratory 5 scenarios");
    $finish;
  end
  initial #200000 $fatal(1,"Simulation timeout");
endmodule
