// Connect this module directly to the supplied Avalon-MM interface.
module spi_ip_avalon (
    input logic i_clk, i_arstn,
    avalon_mm_intf.agent avalon,
    output logic o_ready, o_busy, o_done, o_irq
);
    spi_ip core (
        .i_clk, .i_arstn, .i_read(avalon.read), .i_write(avalon.write),
        .i_address(32'(avalon.address)), .i_writedata(avalon.writedata),
        .i_byteenable(avalon.byteenable), .o_waitrequest(avalon.waitrequest),
        .o_readdatavalid(avalon.readdatavalid), .o_writeresponsevalid(avalon.writeresponsevalid),
        .o_readdata(avalon.readdata), .o_response(avalon.response),
        .o_ready, .o_busy, .o_done, .o_irq
    );
endmodule
