module spi_test_rom (
  input logic  [4:0]  addr_i,

  output logic [17:0] word_o
);
  // {CPOL, CPHA, SLAVE_TX[7:0], MASTER_TX[7:0]}.
  always_comb begin
    case( addr_i )
      5'd0:  word_o = {2'd0, 16'h59A6};
      5'd1:  word_o = {2'd1, 16'h18E7};
      5'd2:  word_o = {2'd2, 16'h55AA};
      5'd3:  word_o = {2'd3, 16'h8041};
      5'd4:  word_o = {2'd0, 16'h00FF};
      5'd5:  word_o = {2'd1, 16'hFF00};
      5'd6:  word_o = {2'd2, 16'h8181};
      5'd7:  word_o = {2'd3, 16'h0180};
      5'd8:  word_o = {2'd0, 16'hA55A};
      5'd9:  word_o = {2'd1, 16'h3CC3};
      5'd10: word_o = {2'd2, 16'h0FF0};
      5'd11: word_o = {2'd3, 16'h7F02};
      5'd12: word_o = {2'd0, 16'h10BE};
      5'd13: word_o = {2'd1, 16'hED24};
      5'd14: word_o = {2'd2, 16'h6F09};
      5'd15: word_o = {2'd3, 16'h8901};
      5'd16: word_o = {2'd0, 16'h7B16};
      5'd17: word_o = {2'd1, 16'h8EC4};
      5'd18: word_o = {2'd2, 16'h1234};
      5'd19: word_o = {2'd3, 16'h5678};
      5'd20: word_o = {2'd0, 16'h9ABC};
      5'd21: word_o = {2'd1, 16'hDEF0};
      5'd22: word_o = {2'd2, 16'hD20B};
      5'd23: word_o = {2'd3, 16'h35FE};
      5'd24: word_o = {2'd0, 16'h0A03};
      5'd25: word_o = {2'd1, 16'h4020};
      5'd26: word_o = {2'd2, 16'h918A};
      5'd27: word_o = {2'd3, 16'hB621};
      5'd28: word_o = {2'd0, 16'hE12C};
      5'd29: word_o = {2'd1, 16'h14F7};
      5'd30: word_o = {2'd2, 16'hDB5D};
      5'd31: word_o = {2'd3, 16'hF11F};
      default: word_o = 18'b0;
    endcase
  end
endmodule
