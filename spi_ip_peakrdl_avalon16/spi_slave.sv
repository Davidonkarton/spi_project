module spi_slave (
  input  logic       i_clk,
  input  logic       i_rst,
  input  logic       i_srst,

  input  logic       i_ss_n,
  input  logic       i_sclk,
  input  logic       i_cpol,
  input  logic       i_cpha,
  input  logic       i_mosi,
  input  logic [7:0] i_tx_data,

  output logic       o_miso,
  output logic       o_rx_valid,

  output logic [7:0] o_rx_data
);
  typedef enum logic [1:0] {
    IDLE_S,
    TRANSFER_S,
    DONE_S
  } state_t;

  state_t state;
  state_t next_state;
  logic       ss_level, ss_rise, ss_fall, sclk_rise, sclk_fall;
  logic       leading, trailing, sample_edge, shift_edge, load, sample_en, shift_en;
  logic [3:0] bit_count;
  logic [7:0] tx_q, rx_q;

  spi_edge #(
    .RESET_LEVEL ( 1'b1 )
  ) ss_edges (
    .i_clk   ( i_clk    ),
    .i_rst   ( i_rst    ),
    .i_srst  ( i_srst   ),
    .i_pin   ( i_ss_n   ),
    .o_level ( ss_level ),
    .o_rise  ( ss_rise  ),
    .o_fall  ( ss_fall  )
  );

  spi_edge sclk_edges (
    .i_clk   ( i_clk     ),
    .i_rst   ( i_rst     ),
    .i_srst  ( i_srst    ),

    .i_pin   ( i_sclk    ),

    .o_level (           ),
    .o_rise  ( sclk_rise ),

    .o_fall  ( sclk_fall )
  );

  assign leading  = ( i_cpol ) ? ( sclk_fall ) : ( sclk_rise );
  assign trailing = ( i_cpol ) ? ( sclk_rise ) : ( sclk_fall );

  always_comb begin
    case( i_cpha )
      1'b0:    {sample_edge, shift_edge} = {leading, trailing};
      1'b1:    {sample_edge, shift_edge} = {trailing, leading};
      default: {sample_edge, shift_edge} = 2'b00;
    endcase
  end

  assign load      = ( state == IDLE_S ) && ss_fall;
  assign sample_en = ( state == TRANSFER_S ) && ( !ss_level ) && sample_edge;
  assign shift_en  = ( state == TRANSFER_S ) && ( !ss_level )
           && shift_edge && ( bit_count != 4'd0 );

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
        if( load )
          next_state = TRANSFER_S;
      end

      TRANSFER_S: begin
        if( ss_rise )
          next_state = IDLE_S;
        else if( sample_en && ( bit_count == 4'd7 ) )
          next_state = DONE_S;
      end

      DONE_S: begin
        if( ss_rise )
          next_state = IDLE_S;
      end

      default: begin
        next_state = IDLE_S;
      end
    endcase
  end

  always_ff @( posedge i_clk or posedge i_rst )
    if( i_rst )
      o_rx_valid <= 1'b0;
    else if( i_srst )
      o_rx_valid <= 1'b0;
    else
      o_rx_valid <= sample_en && ( bit_count == 4'd7 );

  always_ff @( posedge i_clk or posedge i_rst )
    if( i_rst )
      o_rx_data <= 8'd0;
    else if( i_srst )
      o_rx_data <= 8'd0;
    else if( sample_en && ( bit_count == 4'd7 ) )
      o_rx_data <= {rx_q[6:0], i_mosi};

  spi_count4 counter (
    .i_clk     ( i_clk     ),
    .i_rst     ( i_rst     ),
    .i_srst    ( i_srst    ),

    .i_clear   ( load      ),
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
    .i_parallel_in ( i_tx_data ),

    .o_q           ( tx_q      )
  );

  spi_shift8 rx (
    .i_clk         ( i_clk     ),
    .i_rst         ( i_rst     ),
    .i_srst        ( i_srst    ),

    .i_load        ( load      ),
    .i_shift       ( sample_en ),
    .i_serial_in   ( i_mosi    ),
    .i_parallel_in ( 8'b0      ),

    .o_q           ( rx_q      )
  );

  assign o_miso = ( ss_level ) ? ( 1'b0 ) : ( tx_q[7] );
endmodule
