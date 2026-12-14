module spi_ip (
  input  logic        i_clk,
  input  logic        i_rst,

  input  logic        i_avalon_read,
  input  logic        i_avalon_write,
  input  logic [15:0] i_avalon_address,
  input  logic [31:0] i_avalon_writedata,
  input  logic [3:0]  i_avalon_byteenable,

  output logic        o_avalon_waitrequest,
  output logic        o_avalon_readdatavalid,
  output logic        o_avalon_writeresponsevalid,
  output logic [31:0] o_avalon_readdata,
  output logic [1:0]  o_avalon_response,

  output logic        o_ready,
  output logic        o_busy,
  output logic        o_done,
  output logic        o_irq
);
  logic       reset_req, start_req, cpol, cpha, start_rejected;
  logic       done_set, done_clear, error_set, error_clear, rx_write;
  logic       core_srst, core_start, core_cpol, core_cpha, core_busy, core_done;
  logic [7:0] clkdiv, master_tx, slave_tx, master_rx, slave_rx;
  logic [7:0] core_clkdiv, core_master_tx, core_slave_tx, core_master_rx, core_slave_rx;

  avalon_mm_intf #(
    .DATA_WIDTH ( 32 ),
    .ADDR_WIDTH ( 16 )
  ) avalon_if();

  assign avalon_if.read       = i_avalon_read;
  assign avalon_if.write      = i_avalon_write;
  assign avalon_if.address    = i_avalon_address;
  assign avalon_if.writedata  = i_avalon_writedata;
  assign avalon_if.byteenable = i_avalon_byteenable;

  assign o_avalon_waitrequest        = avalon_if.waitrequest;
  assign o_avalon_readdatavalid      = avalon_if.readdatavalid;
  assign o_avalon_writeresponsevalid = avalon_if.writeresponsevalid;
  assign o_avalon_readdata           = avalon_if.readdata;
  assign o_avalon_response           = avalon_if.response;

  spi_regs_wrap register_space (
    .i_clk                ( i_clk                ),
    .i_rst                ( i_rst                ),

    .io_avalon           ( avalon_if.agent      ),

    .o_reset_req          ( reset_req            ),

    .o_start_req          ( start_req            ),
    .o_cpol               ( cpol                 ),

    .o_cpha               ( cpha                 ),
    .o_clkdiv             ( clkdiv               ),

    .o_master_tx          ( master_tx            ),
    .o_slave_tx           ( slave_tx             ),

    .o_done               ( o_done               ),
    .o_start_rejected     ( start_rejected       ),
    .i_ready              ( o_ready              ),
    .i_busy               ( o_busy               ),
    .i_done_set           ( done_set             ),
    .i_done_clear         ( done_clear           ),
    .i_error_set          ( error_set            ),
    .i_error_clear        ( error_clear          ),
    .i_rx_write           ( rx_write             ),
    .i_master_rx          ( master_rx            ),
    .i_slave_rx           ( slave_rx             )
  );

  spi_control control (
    .i_clk            ( i_clk          ),
    .i_rst            ( i_rst          ),

    .i_reset_req      ( reset_req      ),
    .i_start_req      ( start_req      ),
    .i_cpol           ( cpol           ),
    .i_cpha           ( cpha           ),
    .i_clkdiv         ( clkdiv         ),
    .i_master_tx      ( master_tx      ),
    .i_slave_tx       ( slave_tx       ),
    .i_core_busy      ( core_busy      ),
    .i_core_done      ( core_done      ),
    .i_core_master_rx ( core_master_rx ),
    .i_core_slave_rx  ( core_slave_rx  ),

    .o_core_srst      ( core_srst      ),

    .o_core_start     ( core_start     ),
    .o_core_cpol      ( core_cpol      ),

    .o_core_cpha      ( core_cpha      ),
    .o_core_clkdiv    ( core_clkdiv    ),

    .o_core_master_tx ( core_master_tx ),
    .o_core_slave_tx  ( core_slave_tx  ),

    .o_ready          ( o_ready        ),
    .o_busy           ( o_busy         ),

    .o_done_set       ( done_set       ),
    .o_done_clear     ( done_clear     ),

    .o_error_set      ( error_set      ),
    .o_error_clear    ( error_clear    ),

    .o_rx_write       ( rx_write       ),
    .o_master_rx      ( master_rx      ),

    .o_slave_rx       ( slave_rx       )
  );

  spi_core core (
    .i_clk         ( i_clk          ),
    .i_rst         ( i_rst          ),
    .i_srst        ( core_srst      ),

    .i_start       ( core_start     ),
    .i_cpol        ( core_cpol      ),
    .i_cpha        ( core_cpha      ),
    .i_clkdiv      ( core_clkdiv    ),
    .i_master_tx   ( core_master_tx ),
    .i_slave_tx    ( core_slave_tx  ),

    .o_busy        ( core_busy      ),
    .o_done        ( core_done      ),

    .o_slave_valid (                ),
    .o_master_rx   ( core_master_rx ),

    .o_slave_rx    ( core_slave_rx  )
  );

  assign o_irq = o_done || start_rejected;
endmodule
