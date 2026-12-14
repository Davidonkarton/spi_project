`timescale 1ns/1ps
module tb_spi_ip;
  localparam logic [15:0] VERSION = 0, RESET = 1, START = 2,
    STATUS = 3, CONFIG = 4, TXDATA = 5, RXDATA = 6, ERROR_REG = 7;
  logic        clk = 0, rst = 1;
  logic        ready, busy, done, irq;
  logic [31:0] data;
  avalon_mm_intf #( .ADDR_WIDTH( 16 ) ) avalon();

  spi_ip dut (
    .i_clk                       ( clk                       ),
    .i_rst                       ( rst                       ),

    .i_avalon_read               ( avalon.read               ),
    .i_avalon_write              ( avalon.write              ),
    .i_avalon_address            ( avalon.address            ),
    .i_avalon_writedata          ( avalon.writedata          ),
    .i_avalon_byteenable         ( avalon.byteenable         ),

    .o_avalon_waitrequest        ( avalon.waitrequest        ),
    .o_avalon_readdatavalid      ( avalon.readdatavalid      ),
    .o_avalon_writeresponsevalid ( avalon.writeresponsevalid ),
    .o_avalon_readdata           ( avalon.readdata           ),
    .o_avalon_response           ( avalon.response           ),

    .o_ready                     ( ready                     ),
    .o_busy                      ( busy                      ),
    .o_done                      ( done                      ),
    .o_irq                       ( irq                       )
  );
  always #5 clk = !clk;

  task automatic mm(
    input logic wr,
    input logic [15:0] address,
    input logic [31:0] value,
    input logic [3:0] mask,
    input logic expect_error,
    output logic [31:0] result
  );
    @( negedge clk );
    avalon.read = !wr;
    avalon.write = wr;
    avalon.address = address;
    avalon.writedata = value;
    avalon.byteenable = mask;
    do @( posedge clk ); while( avalon.waitrequest );
    if( wr ? avalon.writeresponsevalid : avalon.readdatavalid ) begin
      sample_response( wr, address, expect_error, result );
      @( negedge clk );
      avalon.read = 0;
      avalon.write = 0;
    end else begin
      @( negedge clk );
      avalon.read = 0;
      avalon.write = 0;
      do @( posedge clk );
      while( !( wr ? avalon.writeresponsevalid : avalon.readdatavalid ) );
      sample_response( wr, address, expect_error, result );
    end
  endtask

  task automatic sample_response(
    input logic wr,
    input logic [15:0] address,
    input logic expect_error,
    output logic [31:0] result
  );
    result = avalon.readdata;
    if( avalon.response !== ( expect_error ? 2'b10 : 2'b00 ) )
      $fatal(1, "Avalon response mismatch address=%h write=%b", address, wr);
    if( wr ? avalon.readdatavalid : avalon.writeresponsevalid )
      $fatal(1, "Unexpected response-valid signal");
  endtask

  task automatic wr(
    input logic [15:0] address, input logic [31:0] value,
    input logic [3:0] mask = 4'hf
  );
    logic [31:0] unused;
    mm( 1, address, value, mask, 0, unused );
  endtask

  task automatic expect_read( input logic [15:0] address, input logic [31:0] expected );
    logic [31:0] result;
    mm( 0, address, 0, 0, 0, result );
    if( result !== expected )
      $fatal(1, "READ %h returned %h expected %h", address, result, expected);
  endtask

  task automatic wait_done;
    do mm( 0, STATUS, 0, 0, 0, data ); while( data[2] !== 1'b1 );
    if( data !== 32'h5 || ( !ready ) || busy || ( !done ) || ( !irq ) )
      $fatal(1, "Completion/status outputs are inconsistent");
  endtask

  initial begin
    avalon.read = 0;
    avalon.write = 0;
    avalon.address = 0;
    avalon.writedata = 0;
    avalon.byteenable = 0;
    $dumpfile("spi_ip.vcd");
    $dumpvars( 0, tb_spi_ip );
    repeat( 3 ) @( negedge clk );
    rst = 0;
    expect_read( VERSION, 32'h00010000 );
    expect_read( CONFIG, 32'h00000300 );
    expect_read( STATUS, 1 );
    expect_read( RXDATA, 0 );
    mm( 0, 32'd8, 0, 0, 1, data );
    mm( 0, 16'h8000, 0, 0, 1, data );
    mm( 1, VERSION, 0, 4'hf, 1, data );
    mm( 0, START, 0, 0, 1, data );
    wr( START, 0 );
    wr( START, 1, 4'b0010 );
    expect_read( STATUS, 1 );
    for( int mode = 0; mode<4; mode++ ) begin
      wr( CONFIG, 32'h300 | 32'( mode ) );
      wr( TXDATA, 32'h59a6 );
      wr( START, 1 );
      expect_read( STATUS, 2 );
      wait_done();
      expect_read( RXDATA, 32'ha659 );
      expect_read( STATUS, 5 );
      wr( STATUS, 4, 4'b0010 );
      expect_read( STATUS, 5 );
      wr( STATUS, 4 );
      expect_read( STATUS, 1 );
      if( irq )
        $fatal(1, "Completion IRQ did not clear");
      $display("PASS SPI mode %0d, RXDATA=0000a659", mode);
    end

    wr( CONFIG, 32'h1000 );
    wr( TXDATA, 32'h59a6 );
    wr( START, 1 );
    wr( TXDATA, 32'h1122 );
    wr( START, 1 );
    expect_read( ERROR_REG, 1 );
    if( ( !busy ) || ( !irq ) )
      $fatal(1, "Busy rejection did not raise IRQ");
    wait_done();
    expect_read( RXDATA, 32'ha659 );
    wr( ERROR_REG, 1 );
    if( !irq )
      $fatal(1, "DONE must hold IRQ after clearing ERROR");
    wr( START, 1 );
    expect_read( STATUS, 2 );
    wait_done();
    expect_read( RXDATA, 32'h2211 );
    $display("PASS busy rejection, IRQ, and in-flight configuration snapshot");

    wr( START, 1 );
    expect_read( STATUS, 2 );
    wr( START, 1 );
    expect_read( ERROR_REG, 1 );
    wr( RESET, 1 );
    expect_read( STATUS, 1 );
    expect_read( RXDATA, 0 );
    expect_read( ERROR_REG, 0 );
    expect_read( TXDATA, 32'h1122 );
    expect_read( CONFIG, 32'h1000 );
    if( irq )
      $fatal(1, "Reset did not clear IRQ");
    repeat( 400 ) @( negedge clk );
    expect_read( STATUS, 1 );
    $display("PASS software reset aborts the frame and preserves config/TX");
    wr( START, 1 );
    wait_done();
    expect_read( RXDATA, 32'h2211 );
    @( negedge clk );
    rst = 1;
    repeat( 2 ) @( negedge clk );
    rst = 0;
    expect_read( CONFIG, 32'h300 );
    expect_read( TXDATA, 0 );
    expect_read( RXDATA, 0 );
    expect_read( STATUS, 1 );
    if( irq )
      $fatal(1, "System reset did not clear IRQ");
    $display("PASS restart after software reset, and system reset");
    $display("PASS all Avalon-MM/SPI integration scenarios");
    $finish;
  end
  initial #200000 $fatal(1, "Simulation timeout");
endmodule
