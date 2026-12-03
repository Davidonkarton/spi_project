module spi_master (
  input logic        clk_i,
  input logic        rst_i,
  input logic        srst_i,

  input logic        start_i,
  input logic        cpol_i,
  input logic        cpha_i,
  input logic        miso_i,
  input logic  [7:0] clkdiv_i,
  input logic  [7:0] tx_data_i,

  output logic       ss_n_o,
  output logic       sclk_o,

  output logic       mosi_o,
  output logic       busy_o,

  output logic       done_o,
  output logic [7:0] rx_data_o
);
  localparam logic [7:0] MIN_CLKDIV = 8'd3;

  typedef enum logic [1:0] {IDLE_S, TRANSFER_S, HOLD_S, DONE_S} state_t;
  state_t state, next_state;
  logic [2:0] r_ctrl;
  logic [7:0] r_clkdiv, r_tx_data, tx_q, rx_q;
  logic [3:0] bit_count;
  logic       start, load, tick, phase, sample_en, shift_en, end_clock;

  assign start     = ( state == IDLE_S ) && start_i;
  assign load      = ( state == TRANSFER_S ) && r_ctrl[2];
  assign sample_en = tick && ( state == TRANSFER_S ) && ( phase == r_ctrl[0] );
  assign shift_en  = tick && ( state == TRANSFER_S ) && ( phase != r_ctrl[0] )
           && ( bit_count != 0 ) && ( bit_count != 8 );
  assign end_clock = tick && phase
            && ( ( bit_count == 8 ) || ( r_ctrl[0] && ( bit_count == 7 ) ) );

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

      DONE_S: next_state = IDLE_S;
      default: next_state = IDLE_S;
    endcase
  end

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      state <= IDLE_S;
    else if( srst_i )
      state <= IDLE_S;
    else
      state <= next_state;

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      r_ctrl <= 0;
    else if( srst_i )
      r_ctrl <= 0;
    else if( start )
      r_ctrl <= {1'b1, cpol_i, cpha_i};
    else
      r_ctrl <= {1'b0, r_ctrl[1:0]};

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      r_clkdiv <= MIN_CLKDIV;
    else if( srst_i )
      r_clkdiv <= MIN_CLKDIV;
    else if( start )
      r_clkdiv <= ( clkdiv_i < MIN_CLKDIV ) ? ( MIN_CLKDIV ) : ( clkdiv_i );

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      r_tx_data <= 0;
    else if( srst_i )
      r_tx_data <= 0;
    else if( start )
      r_tx_data <= tx_data_i;

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      phase <= 0;
    else if( srst_i )
      phase <= 0;
    else if( tick && ( state == TRANSFER_S ) )
      phase <= !phase;

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      rx_data_o <= 0;
    else if( srst_i )
      rx_data_o <= 0;
    else if( ( state == HOLD_S ) && tick )
      rx_data_o <= rx_q;

  spi_divider divider (
    .clk_i    ( clk_i ),
    .rst_i    ( rst_i ),
    .srst_i   ( srst_i ),
    .enable_i ( ( ( state == TRANSFER_S ) && ( !load ) ) || ( state == HOLD_S ) ),
    .limit_i  ( r_clkdiv ),
    .tick_o   ( tick )
  );
  spi_count4 counter (
    .clk_i     ( clk_i ),
    .rst_i     ( rst_i ),
    .srst_i    ( srst_i ),
    .clear_i   ( start ),
    .advance_i ( sample_en ),
    .q_o       ( bit_count )
  );
  spi_shift8 tx (
    .clk_i         ( clk_i ),
    .rst_i         ( rst_i ),
    .srst_i        ( srst_i ),
    .load_i        ( load ),
    .shift_i       ( shift_en ),
    .serial_in_i   ( 1'b0 ),
    .parallel_in_i ( r_tx_data ),
    .q_o           ( tx_q )
  );
  spi_shift8 rx (
    .clk_i         ( clk_i ),
    .rst_i         ( rst_i ),
    .srst_i        ( srst_i ),
    .load_i        ( start ),
    .shift_i       ( sample_en ),
    .serial_in_i   ( miso_i ),
    .parallel_in_i ( 8'b0 ),
    .q_o           ( rx_q )
  );

  assign sclk_o = ( state == IDLE_S ) ? ( cpol_i ) : ( phase ^ r_ctrl[1] );
  assign mosi_o = tx_q[7];
  assign ss_n_o = !( ( state == TRANSFER_S ) || ( state == HOLD_S ) );
  assign busy_o = ( state != IDLE_S );
  assign done_o = ( state == DONE_S );
endmodule
