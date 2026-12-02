module spi_stand (
    input wire i_clk, i_arstn,
    input wire i_button1_n, i_fifo_pop,
    output wire o_busy, o_fifo_empty,
    output reg o_done, o_error,
    output wire [15:0] o_fifo_data,
    output wire [5:0] o_fifo_count
);
    localparam [3:0] IDLE=0, CONFIGURE=1, LOAD_TX=2, START_SPI=3,
                     WAIT_IRQ=4, READ_STATUS=5, READ_RX=6, ACK=7, RESET_IP=8;
    localparam [5:0] MEM_DEPTH = 6'd32;
    wire clk_work = i_clk;
    reg button_meta, button_sync, button_prev;
    reg [3:0] state;
    reg [4:0] rom_addr;
    reg [9:0] timeout_count;
    reg pending;
    wire [17:0] rom_word;
    wire [15:0] expected_rx = {rom_word[7:0], rom_word[15:8]};
    wire start_work = button_prev && !button_sync && (state == IDLE);
    wire bus_request = (state != IDLE) && (state != WAIT_IRQ);
    wire mm_write = (state != READ_STATUS) && (state != READ_RX);
    wire mm_waitrequest, mm_rvalid, mm_wvalid, irq, fifo_full;
    wire [1:0] mm_response;
    wire [31:0] mm_rdata;
    reg [31:0] mm_address, mm_writedata;
    wire mm_read_req = bus_request && !pending && !mm_write;
    wire mm_write_req = bus_request && !pending && mm_write;
    wire accepted = (mm_read_req || mm_write_req) && !mm_waitrequest;
    wire transfer = (pending || accepted) && (mm_write ? mm_wvalid : mm_rvalid);
    wire mm_error = mm_response != 2'b00;
    wire bus_fail = transfer && (mm_error ||
        ((state == READ_STATUS) && (mm_rdata != 32'h5)) ||
        ((state == READ_RX) && (fifo_full || (mm_rdata != {16'b0, expected_rx}))));
    wire timeout = (state == WAIT_IRQ) && !irq && (&timeout_count);
    wire fifo_push = transfer && !bus_fail && (state == READ_RX);
    wire last_frame = {1'b0, rom_addr} == MEM_DEPTH - 6'd1;
    wire finished = transfer && !mm_error && (state == ACK) && last_frame;

    assign o_busy = state != IDLE;

    always @(posedge clk_work or negedge i_arstn)
        if (!i_arstn) {button_prev, button_sync, button_meta} <= 3'b111;
        else {button_prev, button_sync, button_meta} <= {button_sync, button_meta, i_button1_n};
    always @(posedge clk_work or negedge i_arstn)
        if (!i_arstn) pending <= 0;
        else if (!bus_request || transfer) pending <= 0;
        else if (accepted) pending <= 1;
    always @(posedge clk_work or negedge i_arstn)
        if (!i_arstn) rom_addr <= 0;
        else if (start_work) rom_addr <= 0;
        else if (transfer && !mm_error && (state == ACK) && !last_frame)
            rom_addr <= rom_addr + 1'b1;
    always @(posedge clk_work or negedge i_arstn)
        if (!i_arstn) timeout_count <= 0;
        else if (state != WAIT_IRQ) timeout_count <= 0;
        else timeout_count <= timeout_count + 1'b1;
    always @(posedge clk_work or negedge i_arstn)
        if (!i_arstn) o_done <= 0;
        else if (start_work) o_done <= 0;
        else if (finished || bus_fail || timeout) o_done <= 1;
    always @(posedge clk_work or negedge i_arstn)
        if (!i_arstn) o_error <= 0;
        else if (start_work) o_error <= 0;
        else if (bus_fail || timeout) o_error <= 1;

    always @(posedge clk_work or negedge i_arstn)
        if (!i_arstn) state <= IDLE;
        else if (bus_fail || timeout) state <= IDLE;
        else case (state)
            IDLE: if (start_work) state <= RESET_IP;
            RESET_IP: if (transfer) state <= CONFIGURE;
            CONFIGURE: if (transfer) state <= LOAD_TX;
            LOAD_TX: if (transfer) state <= START_SPI;
            START_SPI: if (transfer) state <= WAIT_IRQ;
            WAIT_IRQ: if (irq) state <= READ_STATUS;
            READ_STATUS: if (transfer) state <= READ_RX;
            READ_RX: if (transfer) state <= ACK;
            ACK: if (transfer) state <= last_frame ? IDLE : CONFIGURE;
            default: state <= IDLE;
        endcase

    always @* begin
        mm_address = 0;
        mm_writedata = 0;
        case (state)
            RESET_IP:  begin mm_address = 32'd1; mm_writedata = 32'h1; end
            CONFIGURE: begin mm_address = 32'd4; mm_writedata = {24'h000003, 6'b0, rom_word[17:16]}; end
            LOAD_TX:   begin mm_address = 32'd5; mm_writedata = {16'b0, rom_word[15:0]}; end
            START_SPI: begin mm_address = 32'd2; mm_writedata = 32'h1; end
            READ_STATUS: mm_address = 32'd3;
            READ_RX: mm_address = 32'd6;
            ACK: begin mm_address = 32'd3; mm_writedata = 32'h4; end
            default: begin end
        endcase
    end

    spi_test_rom test_rom(rom_addr, rom_word);
    spi_result_fifo result_fifo(clk_work, i_arstn, start_work, fifo_push, i_fifo_pop,
        mm_rdata[15:0], o_fifo_data, o_fifo_empty, fifo_full, o_fifo_count);
`ifdef USE_AVALON_INTERFACE
    avalon_mm_intf bus();
    assign bus.read = mm_read_req;
    assign bus.write = mm_write_req;
    assign bus.address = mm_address;
    assign bus.writedata = mm_writedata;
    assign bus.byteenable = 4'hf;
    assign mm_waitrequest = bus.waitrequest;
    assign mm_rvalid = bus.readdatavalid;
    assign mm_wvalid = bus.writeresponsevalid;
    assign mm_rdata = bus.readdata;
    assign mm_response = bus.response;
    spi_ip_avalon dut (
        .i_clk(clk_work), .i_arstn(i_arstn), .avalon(bus),
        .o_ready(), .o_busy(), .o_done(), .o_irq(irq)
    );
`else
    spi_ip dut (
        .i_clk(clk_work), .i_arstn(i_arstn),
        .i_read(mm_read_req), .i_write(mm_write_req),
        .i_address(mm_address), .i_writedata(mm_writedata), .i_byteenable(4'hf),
        .o_waitrequest(mm_waitrequest), .o_readdatavalid(mm_rvalid),
        .o_writeresponsevalid(mm_wvalid), .o_readdata(mm_rdata), .o_response(mm_response),
        .o_ready(), .o_busy(), .o_done(), .o_irq(irq)
    );
`endif
endmodule
