// Flat implementation of spi_regs.rdl for the Quartus II 9.1 project.
module spi_regs_wrap (
    input wire clk, arst_n,
    input wire read, write,
    input wire [31:0] address, writedata,
    input wire [3:0] byteenable,
    output wire waitrequest,
    output reg readdatavalid, writeresponsevalid,
    output reg [31:0] readdata,
    output reg [1:0] response,

    output reg reset_req, start_req, cpol, cpha,
    output reg [7:0] clkdiv, master_tx, slave_tx,
    output reg done, start_rejected,
    input wire ready, busy, done_set, done_clear, error_set, error_clear,
    input wire rx_write,
    input wire [7:0] master_rx, slave_rx
);
    localparam [31:0] VERSION = 0, RESET = 1, START = 2, STATUS = 3,
                      CONFIG = 4, TXDATA = 5, RXDATA = 6, ERROR_REG = 7;
    wire write_access = write && !read && !waitrequest;
    wire read_access = read && !write && !waitrequest;
    wire invalid_write = (address > ERROR_REG) || (address == VERSION) || (address == RXDATA);
    reg [7:0] stored_master_rx, stored_slave_rx;
    reg [31:0] read_value;
    reg invalid_read;

    assign waitrequest = !arst_n;

    always @* begin
        read_value = 32'b0;
        invalid_read = 1'b0;
        case (address)
            VERSION: read_value = 32'h00010000;
            STATUS: read_value = {29'b0, done, busy, ready};
            CONFIG: read_value = {16'b0, clkdiv, 6'b0, cpha, cpol};
            TXDATA: read_value = {16'b0, slave_tx, master_tx};
            RXDATA: read_value = {16'b0, stored_slave_rx, stored_master_rx};
            ERROR_REG: read_value = {31'b0, start_rejected};
            default: invalid_read = 1'b1;
        endcase
    end

    // Responses are registered. Commands are accepted on read/write && !waitrequest.
    always @(posedge clk or negedge arst_n)
        if (!arst_n) readdatavalid <= 1'b0;
        else readdatavalid <= read_access;
    always @(posedge clk or negedge arst_n)
        if (!arst_n) writeresponsevalid <= 1'b0;
        else writeresponsevalid <= write_access;
    always @(posedge clk or negedge arst_n)
        if (!arst_n) readdata <= 32'b0;
        else if (read_access) readdata <= read_value;
    always @(posedge clk or negedge arst_n)
        if (!arst_n) response <= 2'b00;
        else if (write_access) response <= invalid_write ? 2'b10 : 2'b00;
        else if (read_access) response <= invalid_read ? 2'b10 : 2'b00;

    always @(posedge clk or negedge arst_n)
        if (!arst_n) reset_req <= 1'b0;
        else reset_req <= write_access && address == RESET && byteenable[0] && writedata[0];
    always @(posedge clk or negedge arst_n)
        if (!arst_n) start_req <= 1'b0;
        else start_req <= write_access && address == START && byteenable[0] && writedata[0];
    always @(posedge clk or negedge arst_n)
        if (!arst_n) cpol <= 1'b0;
        else if (write_access && address == CONFIG && byteenable[0]) cpol <= writedata[0];
    always @(posedge clk or negedge arst_n)
        if (!arst_n) cpha <= 1'b0;
        else if (write_access && address == CONFIG && byteenable[0]) cpha <= writedata[1];
    always @(posedge clk or negedge arst_n)
        if (!arst_n) clkdiv <= 8'd3;
        else if (write_access && address == CONFIG && byteenable[1]) clkdiv <= writedata[15:8];
    always @(posedge clk or negedge arst_n)
        if (!arst_n) master_tx <= 8'b0;
        else if (write_access && address == TXDATA && byteenable[0]) master_tx <= writedata[7:0];
    always @(posedge clk or negedge arst_n)
        if (!arst_n) slave_tx <= 8'b0;
        else if (write_access && address == TXDATA && byteenable[1]) slave_tx <= writedata[15:8];
    always @(posedge clk or negedge arst_n)
        if (!arst_n) stored_master_rx <= 8'b0;
        else if (rx_write) stored_master_rx <= master_rx;
    always @(posedge clk or negedge arst_n)
        if (!arst_n) stored_slave_rx <= 8'b0;
        else if (rx_write) stored_slave_rx <= slave_rx;
    always @(posedge clk or negedge arst_n)
        if (!arst_n) done <= 1'b0;
        else if (done_set) done <= 1'b1;
        else if (done_clear || (write_access && address == STATUS && byteenable[0] && writedata[2]))
            done <= 1'b0;
    always @(posedge clk or negedge arst_n)
        if (!arst_n) start_rejected <= 1'b0;
        else if (error_set) start_rejected <= 1'b1;
        else if (error_clear || (write_access && address == ERROR_REG && byteenable[0] && writedata[0]))
            start_rejected <= 1'b0;
endmodule
