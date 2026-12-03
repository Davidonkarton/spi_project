// Flat implementation of spi_regs.rdl for the Quartus II 9.1 project.
module spi_regs_wrap (
  input logic         clk_i,
  input logic         rst_i,

  input logic         read_i,
  input logic         write_i,
  input logic  [31:0] address_i,
  input logic  [31:0] writedata_i,
  input logic  [3:0]  byteenable_i,

  output logic        waitrequest_o,
  output logic        readdatavalid_o,

  output logic        writeresponsevalid_o,
  output logic [31:0] readdata_o,

  output logic [1:0]  response_o,

  output logic        reset_req_o,

  output logic        start_req_o,
  output logic        cpol_o,

  output logic        cpha_o,
  output logic [7:0]  clkdiv_o,

  output logic [7:0]  master_tx_o,
  output logic [7:0]  slave_tx_o,

  output logic        done_o,
  output logic        start_rejected_o,
  input logic         ready_i,
  input logic         busy_i,
  input logic         done_set_i,
  input logic         done_clear_i,
  input logic         error_set_i,
  input logic         error_clear_i,
  input logic         rx_write_i,
  input logic  [7:0]  master_rx_i,
  input logic  [7:0]  slave_rx_i
);
  localparam logic [31:0] VERSION   = 32'd0;
  localparam logic [31:0] RESET     = 32'd1;
  localparam logic [31:0] START     = 32'd2;
  localparam logic [31:0] STATUS    = 32'd3;
  localparam logic [31:0] CONFIG    = 32'd4;
  localparam logic [31:0] TXDATA    = 32'd5;
  localparam logic [31:0] RXDATA    = 32'd6;
  localparam logic [31:0] ERROR_REG = 32'd7;
  logic write_access;
  assign write_access = write_i && ( !read_i ) && ( !waitrequest_o );
  logic read_access;
  assign read_access = read_i && ( !write_i ) && ( !waitrequest_o );
  logic invalid_write;
  assign invalid_write = ( address_i > ERROR_REG ) || ( address_i == VERSION ) || ( address_i == RXDATA );
  logic [7:0]  stored_master_rx, stored_slave_rx;
  logic [31:0] read_value;
  logic        invalid_read;

  assign waitrequest_o = rst_i;

  always_comb begin
    read_value = 32'b0;
    invalid_read = 1'b0;
    case( address_i )
      VERSION: read_value = 32'h00010000;
      STATUS: read_value = {29'b0, done_o, busy_i, ready_i};
      CONFIG: read_value = {16'b0, clkdiv_o, 6'b0, cpha_o, cpol_o};
      TXDATA: read_value = {16'b0, slave_tx_o, master_tx_o};
      RXDATA: read_value = {16'b0, stored_slave_rx, stored_master_rx};
      ERROR_REG: read_value = {31'b0, start_rejected_o};
      default: invalid_read = 1'b1;
    endcase
  end

  // Responses are registered. Commands are accepted on read_i/write_i && !waitrequest_o.
  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      readdatavalid_o <= 1'b0;
    else
      readdatavalid_o <= read_access;

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      writeresponsevalid_o <= 1'b0;
    else
      writeresponsevalid_o <= write_access;

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      readdata_o <= 32'b0;
    else if( read_access )
      readdata_o <= read_value;

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      response_o <= 2'b00;
    else if( write_access )
      response_o <= ( invalid_write ) ? ( 2'b10 ) : ( 2'b00 );
    else if( read_access )
      response_o <= ( invalid_read ) ? ( 2'b10 ) : ( 2'b00 );

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      reset_req_o <= 1'b0;
    else
      reset_req_o <= write_access && ( address_i == RESET ) && byteenable_i[0] && writedata_i[0];

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      start_req_o <= 1'b0;
    else
      start_req_o <= write_access && ( address_i == START ) && byteenable_i[0] && writedata_i[0];

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      cpol_o <= 1'b0;
    else if( write_access && ( address_i == CONFIG ) && byteenable_i[0] )
      cpol_o <= writedata_i[0];

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      cpha_o <= 1'b0;
    else if( write_access && ( address_i == CONFIG ) && byteenable_i[0] )
      cpha_o <= writedata_i[1];

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      clkdiv_o <= 8'd3;
    else if( write_access && ( address_i == CONFIG ) && byteenable_i[1] )
      clkdiv_o <= writedata_i[15:8];

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      master_tx_o <= 8'b0;
    else if( write_access && ( address_i == TXDATA ) && byteenable_i[0] )
      master_tx_o <= writedata_i[7:0];

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      slave_tx_o <= 8'b0;
    else if( write_access && ( address_i == TXDATA ) && byteenable_i[1] )
      slave_tx_o <= writedata_i[15:8];

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      stored_master_rx <= 8'b0;
    else if( rx_write_i )
      stored_master_rx <= master_rx_i;

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      stored_slave_rx <= 8'b0;
    else if( rx_write_i )
      stored_slave_rx <= slave_rx_i;

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      done_o <= 1'b0;
    else if( done_set_i )
      done_o <= 1'b1;
    else if( done_clear_i || ( write_access && ( address_i == STATUS ) && byteenable_i[0] && writedata_i[2] ) )
      done_o <= 1'b0;

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      start_rejected_o <= 1'b0;
    else if( error_set_i )
      start_rejected_o <= 1'b1;
    else if( error_clear_i || ( write_access && ( address_i == ERROR_REG ) && byteenable_i[0] && writedata_i[0] ) )
      start_rejected_o <= 1'b0;
endmodule
