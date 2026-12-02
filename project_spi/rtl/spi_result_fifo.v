module spi_result_fifo (
    input wire clk, rst_n, clear, push, pop,
    input wire [15:0] data_in,
    output wire [15:0] data_out,
    output wire empty, full,
    output reg [5:0] count
);
    reg [15:0] memory [0:31];
    reg [4:0] wr_ptr, rd_ptr;
    wire read_en = pop && !empty && !clear;
    wire write_en = push && (!full || read_en) && !clear;

    assign empty = count == 0;
    assign full = count == 32;
    assign data_out = empty ? 16'b0 : memory[rd_ptr];

    always @(posedge clk)
        if (write_en) memory[wr_ptr] <= data_in;
    always @(posedge clk or negedge rst_n)
        if (!rst_n) wr_ptr <= 0;
        else if (clear) wr_ptr <= 0;
        else if (write_en) wr_ptr <= wr_ptr + 1'b1;
    always @(posedge clk or negedge rst_n)
        if (!rst_n) rd_ptr <= 0;
        else if (clear) rd_ptr <= 0;
        else if (read_en) rd_ptr <= rd_ptr + 1'b1;
    always @(posedge clk or negedge rst_n)
        if (!rst_n) count <= 0;
        else if (clear) count <= 0;
        else case ({write_en, read_en})
            2'b10: count <= count + 1'b1;
            2'b01: count <= count - 1'b1;
            default: count <= count;
        endcase
endmodule
