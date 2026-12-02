module spi_core (
    input logic i_clk, i_arstn, i_start, i_cpol, i_cpha,
    input logic [7:0] i_clkdiv, i_master_tx, i_slave_tx,
    output logic o_busy, o_done, o_slave_valid,
    output logic [7:0] o_master_rx, o_slave_rx
);
    logic ss_n, sclk, mosi, miso;
    logic [1:0] mode;
    always_ff @(posedge i_clk or negedge i_arstn)
        if (!i_arstn) mode <= 0;
        else if (i_start && !o_busy) mode <= {i_cpol, i_cpha};

    spi_master master(i_clk, i_arstn, i_start, i_cpol, i_cpha, miso,
        i_clkdiv, i_master_tx, ss_n, sclk, mosi, o_busy, o_done, o_master_rx);
    spi_slave slave(i_clk, i_arstn, ss_n, sclk, mode[1], mode[0], mosi,
        i_slave_tx, miso, o_slave_valid, o_slave_rx);
endmodule
