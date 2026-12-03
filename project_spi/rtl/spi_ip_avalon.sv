// Connect this module directly to the supplied Avalon-MM interface.
module spi_ip_avalon (
  input logic           clk_i,
  input logic           rst_i,

  avalon_mm_intf.agent  avalon,
  output logic          ready_o,

  output logic          busy_o,
  output logic          done_o,

  output logic          irq_o
);
  spi_ip core (
    .clk_i                ( clk_i ),
    .rst_i                ( rst_i ),
    .read_i               ( avalon.read ),
    .write_i              ( avalon.write ),
    .address_i            ( 32'( avalon.address ) ),
    .writedata_i          ( avalon.writedata ),
    .byteenable_i         ( avalon.byteenable ),
    .waitrequest_o        ( avalon.waitrequest ),
    .readdatavalid_o      ( avalon.readdatavalid ),
    .writeresponsevalid_o ( avalon.writeresponsevalid ),
    .readdata_o           ( avalon.readdata ),
    .response_o           ( avalon.response ),
    .ready_o              ( ready_o ),
    .busy_o               ( busy_o ),
    .done_o               ( done_o ),
    .irq_o                ( irq_o )
  );
endmodule
