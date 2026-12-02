module spi_master (
    input logic i_clk, i_arstn, i_start, i_cpol, i_cpha, i_miso,
    input logic [7:0] i_clkdiv, i_tx_data,
    output logic o_ss_n, o_sclk, o_mosi, o_busy, o_done,
    output logic [7:0] o_rx_data
);
    typedef enum logic [1:0] {IDLE, TRANSFER, HOLD, DONE} state_t;
    state_t state, next_state;
    logic [2:0] r_ctrl;
    logic [7:0] r_clkdiv, r_tx_data, tx_q, rx_q;
    logic [3:0] bit_count;
    logic start, load, tick, phase, sample_en, shift_en, end_clock;

    assign start = state == IDLE && i_start;
    assign load = state == TRANSFER && r_ctrl[2];
    assign sample_en = tick && state == TRANSFER && phase == r_ctrl[0];
    assign shift_en = tick && state == TRANSFER && phase != r_ctrl[0]
                      && bit_count != 0 && bit_count != 8;
    assign end_clock = tick && phase
                       && (bit_count == 8 || (r_ctrl[0] && bit_count == 7));

    always_comb begin
        next_state = state;
        case (state)
            IDLE: if (start) next_state = TRANSFER;
            TRANSFER: if (end_clock) next_state = HOLD;
            HOLD: if (tick) next_state = DONE;
            DONE: next_state = IDLE;
            default: next_state = IDLE;
        endcase
    end
    always_ff @(posedge i_clk or negedge i_arstn)
        if (!i_arstn) state <= IDLE;
        else state <= next_state;
    always_ff @(posedge i_clk or negedge i_arstn)
        if (!i_arstn) r_ctrl <= 0;
        else if (start) r_ctrl <= {1'b1, i_cpol, i_cpha};
        else r_ctrl <= {1'b0, r_ctrl[1:0]};
    always_ff @(posedge i_clk or negedge i_arstn)
        if (!i_arstn) r_clkdiv <= 3;
        else if (start) r_clkdiv <= i_clkdiv < 3 ? 8'd3 : i_clkdiv;
    always_ff @(posedge i_clk or negedge i_arstn)
        if (!i_arstn) r_tx_data <= 0;
        else if (start) r_tx_data <= i_tx_data;
    always_ff @(posedge i_clk or negedge i_arstn)
        if (!i_arstn) phase <= 0;
        else if (tick && state == TRANSFER) phase <= !phase;
    always_ff @(posedge i_clk or negedge i_arstn)
        if (!i_arstn) o_rx_data <= 0;
        else if (state == HOLD && tick) o_rx_data <= rx_q;

    spi_divider divider(i_clk, i_arstn,
        (state == TRANSFER && !load) || state == HOLD, r_clkdiv, tick);
    spi_count4 counter(i_clk, i_arstn, start, sample_en, bit_count);
    spi_shift8 tx(i_clk, i_arstn, load, shift_en, 1'b0, r_tx_data, tx_q);
    spi_shift8 rx(i_clk, i_arstn, start, sample_en, i_miso, 8'b0, rx_q);

    assign o_sclk = state == IDLE ? i_cpol : phase ^ r_ctrl[1];
    assign o_mosi = tx_q[7];
    assign o_ss_n = !(state == TRANSFER || state == HOLD);
    assign o_busy = state != IDLE;
    assign o_done = state == DONE;
endmodule
