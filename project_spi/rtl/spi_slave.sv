module spi_slave (
  input logic        clk_i,
  input logic        rst_i,
  input logic        srst_i,

  input logic        ss_n_i,
  input logic        sclk_i,
  input logic        cpol_i,
  input logic        cpha_i,
  input logic        mosi_i,
  input logic  [7:0] tx_data_i,

  output logic       miso_o,
  output logic       rx_valid_o,

  output logic [7:0] rx_data_o
);
  typedef enum logic [1:0] {IDLE_S, TRANSFER_S, DONE_S} state_t;
  state_t state, next_state;
  logic       ss_level, ss_rise, ss_fall, sclk_rise, sclk_fall;
  logic       leading, trailing, sample_edge, shift_edge, load, sample_en, shift_en;
  logic [3:0] bit_count;
  logic [7:0] tx_q, rx_q;

  spi_edge #( .RESET_LEVEL( 1'b1 ) ) ss_edges (
    .clk_i   ( clk_i ),
    .rst_i   ( rst_i ),
    .srst_i  ( srst_i ),
    .pin_i   ( ss_n_i ),
    .level_o ( ss_level ),
    .rise_o  ( ss_rise ),
    .fall_o  ( ss_fall )
  );
  spi_edge sclk_edges (
    .clk_i   ( clk_i ),
    .rst_i   ( rst_i ),
    .srst_i  ( srst_i ),
    .pin_i   ( sclk_i ),
    .level_o (),
    .rise_o  ( sclk_rise ),
    .fall_o  ( sclk_fall )
  );

  assign leading  = ( cpol_i ) ? ( sclk_fall ) : ( sclk_rise );
  assign trailing = ( cpol_i ) ? ( sclk_rise ) : ( sclk_fall );

  always_comb begin
    case( cpha_i )
      1'b0: {sample_edge, shift_edge} = {leading, trailing};
      1'b1: {sample_edge, shift_edge} = {trailing, leading};
      default: {sample_edge, shift_edge} = 2'b00;
    endcase
  end
  assign load      = ( state == IDLE_S ) && ss_fall;
  assign sample_en = ( state == TRANSFER_S ) && ( !ss_level ) && sample_edge;
  assign shift_en  = ( state == TRANSFER_S ) && ( !ss_level )
           && shift_edge && ( bit_count != 0 );

  always_comb begin
    next_state = state;
    case( state )
      IDLE_S: begin
        if( load )
          next_state = TRANSFER_S;
      end

      TRANSFER_S: begin
        if( ss_rise )
          next_state = IDLE_S;
        else if( sample_en && ( bit_count == 7 ) )
          next_state = DONE_S;
      end

      DONE_S: begin
        if( ss_rise )
          next_state = IDLE_S;
      end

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
      rx_valid_o <= 0;
    else if( srst_i )
      rx_valid_o <= 0;
    else
      rx_valid_o <= sample_en && ( bit_count == 7 );

  always_ff @( posedge clk_i or posedge rst_i )
    if( rst_i )
      rx_data_o <= 0;
    else if( srst_i )
      rx_data_o <= 0;
    else if( sample_en && ( bit_count == 7 ) )
      rx_data_o <= {rx_q[6:0], mosi_i};

  spi_count4 counter (
    .clk_i     ( clk_i ),
    .rst_i     ( rst_i ),
    .srst_i    ( srst_i ),
    .clear_i   ( load ),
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
    .parallel_in_i ( tx_data_i ),
    .q_o           ( tx_q )
  );
  spi_shift8 rx (
    .clk_i         ( clk_i ),
    .rst_i         ( rst_i ),
    .srst_i        ( srst_i ),
    .load_i        ( load ),
    .shift_i       ( sample_en ),
    .serial_in_i   ( mosi_i ),
    .parallel_in_i ( 8'b0 ),
    .q_o           ( rx_q )
  );
  assign miso_o = ( ss_level ) ? ( 1'b0 ) : ( tx_q[7] );
endmodule
