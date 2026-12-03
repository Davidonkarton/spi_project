module spi_avalon_host_wiring (
  avalon_mm_intf.host        avalon,
  input logic                read_i,
  input logic                write_i,
  input logic         [31:0] address_i,
  input logic         [31:0] writedata_i,
  input logic         [3:0]  byteenable_i,

  output logic               waitrequest_o,
  output logic               readdatavalid_o,

  output logic               writeresponsevalid_o,
  output logic        [31:0] readdata_o,

  output logic        [1:0]  response_o
);
  assign avalon.read          = read_i;
  assign avalon.write         = write_i;
  assign avalon.address       = address_i;
  assign avalon.writedata     = writedata_i;
  assign avalon.byteenable    = byteenable_i;
  assign waitrequest_o        = avalon.waitrequest;
  assign readdatavalid_o      = avalon.readdatavalid;
  assign writeresponsevalid_o = avalon.writeresponsevalid;
  assign readdata_o           = avalon.readdata;
  assign response_o           = avalon.response;
endmodule
