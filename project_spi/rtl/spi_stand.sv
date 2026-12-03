module spi_stand (
  input logic         clk_i,
  input logic         rst_i,

  input logic         button1_n_i,
  input logic         fifo_pop_i,

  output logic        busy_o,
  output logic        fifo_empty_o,

  output logic        done_o,
  output logic        error_o,

  output logic [15:0] fifo_data_o,
  output logic [5:0]  fifo_count_o
);
  typedef enum logic [3:0] {
    IDLE_S,
    RESET_IP_S,
    CONFIGURE_S,
    LOAD_TX_S,
    START_SPI_S,
    WAIT_IRQ_S,
    READ_STATUS_S,
    READ_RX_S,
    ACK_S
  } state_t;
  localparam logic [31:0] RESET_ADDR  = 32'd1;
  localparam logic [31:0] START_ADDR  = 32'd2;
  localparam logic [31:0] STATUS_ADDR = 32'd3;
  localparam logic [31:0] CONFIG_ADDR = 32'd4;
  localparam logic [31:0] TXDATA_ADDR = 32'd5;
  localparam logic [31:0] RXDATA_ADDR = 32'd6;

  localparam [5:0] MEM_DEPTH = 6'd32;
  logic  clk_work;
  logic  button_pressed;
  assign clk_work       = clk_i;
  assign button_pressed = ( !button1_n_i );
  logic button_meta, button_sync, button_prev;
  state_t state, next_state;
  logic [4:0]  rom_addr;
  logic [9:0]  timeout_count;
  logic        pending;
  logic [17:0] rom_word;
  logic [15:0] expected_rx;
  assign expected_rx = {rom_word[7:0], rom_word[15:8]};
  logic start_work;
  assign start_work = ( !button_prev ) && button_sync && ( state == IDLE_S );
  logic bus_request;
  assign bus_request = ( state != IDLE_S ) && ( state != WAIT_IRQ_S );
  logic mm_write;
  assign mm_write = ( state != READ_STATUS_S ) && ( state != READ_RX_S );
  logic        mm_waitrequest, mm_rvalid, mm_wvalid, irq, fifo_full;
  logic [1:0]  mm_response;
  logic [31:0] mm_rdata;
  logic [31:0] mm_address, mm_writedata;
  logic        mm_read_req;
  assign mm_read_req = bus_request && ( !pending ) && ( !mm_write );
  logic mm_write_req;
  assign mm_write_req = bus_request && ( !pending ) && mm_write;
  logic accepted;
  assign accepted = ( mm_read_req || mm_write_req ) && ( !mm_waitrequest );
  logic transfer;
  assign transfer = ( pending || accepted ) && ( ( mm_write ) ? ( mm_wvalid ) : ( mm_rvalid ) );
  logic mm_error;
  assign mm_error = ( mm_response != 2'b00 );
  logic bus_fail;
  assign bus_fail = transfer && ( mm_error ||
    ( ( state == READ_STATUS_S ) && ( mm_rdata != 32'h5 ) ) ||
    ( ( state == READ_RX_S ) && ( fifo_full || ( mm_rdata != {16'b0, expected_rx} ) ) ) );
  logic timeout;
  assign timeout = ( state == WAIT_IRQ_S ) && ( !irq ) && ( &timeout_count );
  logic fifo_push;
  assign fifo_push = transfer && ( !bus_fail ) && ( state == READ_RX_S );
  logic last_frame;
  assign last_frame = {1'b0, rom_addr} == MEM_DEPTH - 6'd1;
  logic finished;
  assign finished = transfer && ( !mm_error ) && ( state == ACK_S ) && last_frame;

  assign busy_o = ( state != IDLE_S );

  always_ff @( posedge clk_work or posedge rst_i )
    if( rst_i )
      button_meta <= 1'b0;
    else
      button_meta <= button_pressed;

  always_ff @( posedge clk_work or posedge rst_i )
    if( rst_i )
      button_sync <= 1'b0;
    else
      button_sync <= button_meta;

  always_ff @( posedge clk_work or posedge rst_i )
    if( rst_i )
      button_prev <= 1'b0;
    else
      button_prev <= button_sync;

  always_ff @( posedge clk_work or posedge rst_i )
    if( rst_i )
      pending <= 0;
    else if( ( !bus_request ) || transfer )
      pending <= 0;
    else if( accepted )
      pending <= 1;

  always_ff @( posedge clk_work or posedge rst_i )
    if( rst_i )
      rom_addr <= 0;
    else if( start_work )
      rom_addr <= 0;
    else if( transfer && ( !mm_error ) && ( state == ACK_S ) && ( !last_frame ) )
      rom_addr <= rom_addr + 1'b1;

  always_ff @( posedge clk_work or posedge rst_i )
    if( rst_i )
      timeout_count <= 0;
    else if( state != WAIT_IRQ_S )
      timeout_count <= 0;
    else
      timeout_count <= timeout_count + 1'b1;

  always_ff @( posedge clk_work or posedge rst_i )
    if( rst_i )
      done_o <= 0;
    else if( start_work )
      done_o <= 0;
    else if( finished || bus_fail || timeout )
      done_o <= 1;

  always_ff @( posedge clk_work or posedge rst_i )
    if( rst_i )
      error_o <= 0;
    else if( start_work )
      error_o <= 0;
    else if( bus_fail || timeout )
      error_o <= 1;

  always_ff @( posedge clk_work or posedge rst_i )
    if( rst_i )
      state <= IDLE_S;
    else
      state <= next_state;

  always_comb begin
    next_state = state;
    if( bus_fail || timeout ) begin
      next_state = IDLE_S;
    end else begin
      case( state )
        IDLE_S: begin
          if( start_work )
            next_state = RESET_IP_S;
        end

        RESET_IP_S: begin
          if( transfer )
            next_state = CONFIGURE_S;
        end

        CONFIGURE_S: begin
          if( transfer )
            next_state = LOAD_TX_S;
        end

        LOAD_TX_S: begin
          if( transfer )
            next_state = START_SPI_S;
        end

        START_SPI_S: begin
          if( transfer )
            next_state = WAIT_IRQ_S;
        end

        WAIT_IRQ_S: begin
          if( irq )
            next_state = READ_STATUS_S;
        end

        READ_STATUS_S: begin
          if( transfer )
            next_state = READ_RX_S;
        end

        READ_RX_S: begin
          if( transfer )
            next_state = ACK_S;
        end

        ACK_S: begin
          if( transfer )
            next_state = ( last_frame ) ? ( IDLE_S ) : ( CONFIGURE_S );
        end

        default: next_state = IDLE_S;
      endcase
    end
  end

  always_comb begin
    mm_address = 0;
    mm_writedata = 0;
    case( state )
      RESET_IP_S:  begin mm_address = RESET_ADDR; mm_writedata = 32'h1; end
      CONFIGURE_S: begin
        mm_address = CONFIG_ADDR;
        mm_writedata = {24'h000003, 6'b0, rom_word[17:16]};
      end

      LOAD_TX_S:   begin mm_address = TXDATA_ADDR; mm_writedata = {16'b0, rom_word[15:0]}; end
      START_SPI_S: begin
        mm_address = START_ADDR;
        mm_writedata = 32'h1;
      end

      READ_STATUS_S: mm_address = STATUS_ADDR;
      READ_RX_S: mm_address = RXDATA_ADDR;
      ACK_S: begin
        mm_address = STATUS_ADDR;
        mm_writedata = 32'h4;
      end

      default: begin end
    endcase
  end

  spi_test_rom test_rom (
    .addr_i ( rom_addr ),
    .word_o ( rom_word )
  );
  spi_result_fifo result_fifo (
    .clk_i      ( clk_work ),
    .rst_i      ( rst_i ),
    .clear_i    ( start_work ),
    .push_i     ( fifo_push ),
    .pop_i      ( fifo_pop_i ),
    .data_in_i  ( mm_rdata[15:0] ),
    .data_out_o ( fifo_data_o ),
    .empty_o    ( fifo_empty_o ),
    .full_o     ( fifo_full ),
    .count_o    ( fifo_count_o )
  );
`ifdef USE_AVALON_INTERFACE
  avalon_mm_intf bus();
  assign bus.read       = mm_read_req;
  assign bus.write      = mm_write_req;
  assign bus.address    = mm_address;
  assign bus.writedata  = mm_writedata;
  assign bus.byteenable = 4'hf;
  assign mm_waitrequest = bus.waitrequest;
  assign mm_rvalid      = bus.readdatavalid;
  assign mm_wvalid      = bus.writeresponsevalid;
  assign mm_rdata       = bus.readdata;
  assign mm_response    = bus.response;
  spi_ip_avalon dut (
    .clk_i   ( clk_work ),
    .rst_i   ( rst_i ),
    .avalon  ( bus ),
    .ready_o (),
    .busy_o  (),
    .done_o  (),
    .irq_o   ( irq )
  );
`else
  spi_ip dut (
    .clk_i                ( clk_work ),
    .rst_i                ( rst_i ),
    .read_i               ( mm_read_req ),
    .write_i              ( mm_write_req ),
    .address_i            ( mm_address ),
    .writedata_i          ( mm_writedata ),
    .byteenable_i         ( 4'hf ),
    .waitrequest_o        ( mm_waitrequest ),
    .readdatavalid_o      ( mm_rvalid ),
    .writeresponsevalid_o ( mm_wvalid ),
    .readdata_o           ( mm_rdata ),
    .response_o           ( mm_response ),
    .ready_o              (),
    .busy_o               (),
    .done_o               (),
    .irq_o                ( irq )
  );
`endif
endmodule
