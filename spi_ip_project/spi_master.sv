module spi_master (
  input  logic       i_clk,
  input  logic       i_rst,
  input  logic       i_srst,

  input  logic       i_start,
  input  logic       i_cpol,
  input  logic       i_cpha,

  input  logic       i_miso,
  input  logic [7:0] i_clkdiv,
  input  logic [7:0] i_tx_data,

  output logic       o_ss_n,
  output logic       o_sclk,
  output logic       o_mosi,

  output logic       o_busy,
  output logic       o_done,
  output logic [7:0] o_rx_data
);
  localparam logic [7:0] MIN_CLKDIV = 8'd3;

  typedef enum logic [1:0] {
    IDLE_S,
    TRANSFER_S,
    HOLD_S,
    DONE_S
  } state_t;

  state_t state;
  state_t next_state;
  logic [2:0] frame_ctrl;
  logic [7:0] frame_clkdiv;
  logic [7:0] frame_tx_data;

  logic [7:0] tx_q;
  logic [7:0] rx_q;
  logic [3:0] bit_count;
  logic       start, load, tick, phase, sample_en, shift_en, end_clock;

  assign start     = ( state == IDLE_S ) && i_start;
  assign load      = ( state == TRANSFER_S ) && frame_ctrl[2];
  assign sample_en = tick && ( state == TRANSFER_S ) && ( phase == frame_ctrl[0] );
  assign shift_en  = tick && ( state == TRANSFER_S ) && ( phase != frame_ctrl[0] )
           && ( bit_count != 4'd0 ) && ( bit_count != 4'd8 );
  assign end_clock = tick && phase
            && ( ( bit_count == 4'd8 ) || ( frame_ctrl[0] && ( bit_count == 4'd7 ) ) );

  always_ff @( posedge i_clk or posedge i_rst )
    if( i_rst )
      state <= IDLE_S;
    else if( i_srst )
      state <= IDLE_S;
    else
      state <= next_state;

  always_comb begin
    next_state = state;

    case( state )
      IDLE_S: begin
        if( start )
          next_state = TRANSFER_S;
      end

      TRANSFER_S: begin
        if( end_clock )
          next_state = HOLD_S;
      end

      HOLD_S: begin
        if( tick )
          next_state = DONE_S;
      end

      DONE_S: begin
        next_state = IDLE_S;
      end

      default: begin
        next_state = IDLE_S;
      end
    endcase
  end

  always_ff @( posedge i_clk or posedge i_rst )
    if( i_rst )
      frame_ctrl <= 3'd0;
    else if( i_srst )
      frame_ctrl <= 3'd0;
    else if( start )
      frame_ctrl <= {1'b1, i_cpol, i_cpha};
    else
      frame_ctrl <= {1'b0, frame_ctrl[1:0]};

  always_ff @( posedge i_clk or posedge i_rst )
    if( i_rst )
      frame_clkdiv <= MIN_CLKDIV;
    else if( i_srst )
      frame_clkdiv <= MIN_CLKDIV;
    else if( start )
      frame_clkdiv <= ( i_clkdiv < MIN_CLKDIV ) ? ( MIN_CLKDIV ) : ( i_clkdiv );

  always_ff @( posedge i_clk or posedge i_rst )
    if( i_rst )
      frame_tx_data <= 8'd0;
    else if( i_srst )
      frame_tx_data <= 8'd0;
    else if( start )
      frame_tx_data <= i_tx_data;

  always_ff @( posedge i_clk or posedge i_rst )
    if( i_rst )
      phase <= 1'b0;
    else if( i_srst )
      phase <= 1'b0;
    else if( tick && ( state == TRANSFER_S ) )
      phase <= ( !phase );

  always_ff @( posedge i_clk or posedge i_rst )
    if( i_rst )
      o_rx_data <= 8'd0;
    else if( i_srst )
      o_rx_data <= 8'd0;
    else if( ( state == HOLD_S ) && tick )
      o_rx_data <= rx_q;

  spi_divider divider (
    .i_clk    ( i_clk    ),
    .i_rst    ( i_rst    ),
    .i_srst   ( i_srst   ),

    .i_enable ( ( ( state == TRANSFER_S ) && ( !load ) ) || ( state == HOLD_S ) ),
    .i_limit  ( frame_clkdiv ),

    .o_tick   ( tick     )
  );

  spi_count4 counter (
    .i_clk     ( i_clk     ),
    .i_rst     ( i_rst     ),
    .i_srst    ( i_srst    ),

    .i_clear   ( start     ),
    .i_advance ( sample_en ),

    .o_q       ( bit_count )
  );

  spi_shift8 tx (
    .i_clk         ( i_clk     ),
    .i_rst         ( i_rst     ),
    .i_srst        ( i_srst    ),

    .i_load        ( load      ),
    .i_shift       ( shift_en  ),
    .i_serial_in   ( 1'b0      ),
    .i_parallel_in ( frame_tx_data ),

    .o_q           ( tx_q      )
  );

  spi_shift8 rx (
    .i_clk         ( i_clk     ),
    .i_rst         ( i_rst     ),
    .i_srst        ( i_srst    ),

    .i_load        ( start     ),
    .i_shift       ( sample_en ),
    .i_serial_in   ( i_miso    ),
    .i_parallel_in ( 8'b0      ),

    .o_q           ( rx_q      )
  );

  assign o_sclk = ( state == IDLE_S ) ? ( i_cpol ) : ( phase ^ frame_ctrl[1] );
  assign o_mosi = tx_q[7];
  assign o_ss_n = ( state != TRANSFER_S ) && ( state != HOLD_S );
  assign o_busy = ( state != IDLE_S );
  assign o_done = ( state == DONE_S );
endmodule
