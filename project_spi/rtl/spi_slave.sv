module spi_slave (
    input logic i_clk, i_arstn, i_ss_n, i_sclk, i_cpol, i_cpha, i_mosi,
    input logic [7:0] i_tx_data,
    output logic o_miso, o_rx_valid,
    output logic [7:0] o_rx_data
);
    typedef enum logic [1:0] {S_IDLE, S_TRANSFER, S_DONE} state_t;
    state_t state, next_state;
    logic ss_level, ss_rise, ss_fall, sclk_rise, sclk_fall;
    logic leading, trailing, sample_edge, shift_edge, load, sample_en, shift_en;
    logic [3:0] bit_count;
    logic [7:0] tx_q, rx_q;

    spi_edge #(.RESET_LEVEL(1'b1)) ss_edges(
        i_clk, i_arstn, i_ss_n, ss_level, ss_rise, ss_fall);
    spi_edge sclk_edges(i_clk, i_arstn, i_sclk, , sclk_rise, sclk_fall);

    assign leading = i_cpol ? sclk_fall : sclk_rise;
    assign trailing = i_cpol ? sclk_rise : sclk_fall;
    always_comb begin
        case (i_cpha)
            1'b0: {sample_edge, shift_edge} = {leading, trailing};
            1'b1: {sample_edge, shift_edge} = {trailing, leading};
            default: {sample_edge, shift_edge} = 2'b00;
        endcase
    end
    assign load = state == S_IDLE && ss_fall;
    assign sample_en = state == S_TRANSFER && !ss_level && sample_edge;
    assign shift_en = state == S_TRANSFER && !ss_level
                      && shift_edge && bit_count != 0;
    always_comb begin
        next_state = state;
        case (state)
            S_IDLE: if (load) next_state = S_TRANSFER;
            S_TRANSFER: if (ss_rise) next_state = S_IDLE;
                        else if (sample_en && bit_count == 7) next_state = S_DONE;
            S_DONE: if (ss_rise) next_state = S_IDLE;
            default: next_state = S_IDLE;
        endcase
    end
    always_ff @(posedge i_clk or negedge i_arstn)
        if (!i_arstn) state <= S_IDLE;
        else state <= next_state;
    always_ff @(posedge i_clk or negedge i_arstn)
        if (!i_arstn) o_rx_valid <= 0;
        else o_rx_valid <= sample_en && bit_count == 7;
    always_ff @(posedge i_clk or negedge i_arstn)
        if (!i_arstn) o_rx_data <= 0;
        else if (sample_en && bit_count == 7) o_rx_data <= {rx_q[6:0], i_mosi};

    spi_count4 counter(i_clk, i_arstn, load, sample_en, bit_count);
    spi_shift8 tx(i_clk, i_arstn, load, shift_en, 1'b0, i_tx_data, tx_q);
    spi_shift8 rx(i_clk, i_arstn, load, sample_en, i_mosi, 8'b0, rx_q);
    assign o_miso = ss_level ? 1'b0 : tx_q[7];
endmodule
