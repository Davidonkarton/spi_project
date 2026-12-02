module spi_shift8 (
    input logic clk, rst_n, load, shift, serial_in,
    input logic [7:0] parallel_in,
    output logic [7:0] q
);
    always_ff @(posedge clk or negedge rst_n)
        if (!rst_n) q <= 0;
        else if (load) q <= parallel_in;
        else if (shift) q <= {q[6:0], serial_in};
endmodule

module spi_count4 (
    input logic clk, rst_n, clear, advance,
    output logic [3:0] q
);
    always_ff @(posedge clk or negedge rst_n)
        if (!rst_n) q <= 0;
        else if (clear) q <= 0;
        else if (advance) q <= q + 1'b1;
endmodule

module spi_divider (
    input logic clk, rst_n, enable,
    input logic [7:0] limit,
    output logic tick
);
    logic [7:0] count;
    assign tick = enable && count == limit;
    always_ff @(posedge clk or negedge rst_n)
        if (!rst_n) count <= 0;
        else if (!enable || tick) count <= 0;
        else count <= count + 1'b1;
endmodule

module spi_edge #(parameter RESET_LEVEL = 1'b0) (
    input logic clk, rst_n, pin,
    output logic level, rise, fall
);
    logic first, previous;
    always_ff @(posedge clk or negedge rst_n)
        if (!rst_n) first <= RESET_LEVEL;
        else first <= pin;
    always_ff @(posedge clk or negedge rst_n)
        if (!rst_n) level <= RESET_LEVEL;
        else level <= first;
    always_ff @(posedge clk or negedge rst_n)
        if (!rst_n) previous <= RESET_LEVEL;
        else previous <= level;
    assign rise = level && !previous;
    assign fall = !level && previous;
endmodule
