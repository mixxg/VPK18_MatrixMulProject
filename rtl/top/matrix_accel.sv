module matrix_accel #(
  parameter int RAM_DEPTH   = 4096, // Number of 16-bit words
  parameter int FIFO_ADDR_W = 10 // Use 1-15 so the count fits in 16 bits
)(
  input  logic                        i_clk,
  input  logic                        i_rst,

  input  logic        [31:0]          i_mem_addr,
  input  logic        [15:0]          i_mem_wdata,
  input  logic                        i_mem_wr_req, i_mem_rd_req,
  output logic        [15:0]          o_mem_rdata,
  output logic                        o_mem_addr_error, o_mem_access_error, // Bits 0-7 load A11, A12, A21, A22, B11, B12, B21 and B22.
  input  logic        [7:0]           i_operand_load,
  input  logic        [3:0]           i_pe_en, // Bits 0-3 select PE1 through PE4
  input  logic                        i_clear,
  input  logic        [3:0]           i_input_frac, i_output_frac,
  input  logic                        i_clip_en,
  input  logic signed [15:0]          i_clip_low, i_clip_high,
  output logic        [3:0]           o_pe_clipped, o_pe_accum_overflow, o_pe_scale_overflow,

  input  logic        [1:0]           i_fifo_pe_sel, // Values 0-3 select the result from PE1 through PE4
  input  logic                        i_fifo_wr_req, i_fifo_rd_req,
  output logic        [15:0]          o_fifo_rdata, o_fifo_count,
  output logic                        o_fifo_rd_valid,
  output logic                        o_fifo_empty, o_fifo_full,
  output logic                        o_fifo_overflow, o_fifo_underflow
);
  localparam int RAM_ADDR_W = (RAM_DEPTH > 1) ? $clog2(RAM_DEPTH) : 1;

  logic [RAM_ADDR_W-1:0] ram_addr;
  logic ram_wr_en, ram_rd_en;
  logic [15:0] fifo_wdata;
  logic [FIFO_ADDR_W:0] fifo_words;

  assign o_mem_addr_error = (i_mem_rd_req || i_mem_wr_req) && (i_mem_addr >= RAM_DEPTH);
  assign o_mem_access_error = i_mem_rd_req && i_mem_wr_req;
  assign ram_addr = i_mem_addr[RAM_ADDR_W-1:0];
  assign ram_rd_en = !i_rst && i_mem_rd_req && !o_mem_addr_error && !o_mem_access_error;
  assign ram_wr_en = !i_rst && i_mem_wr_req && !o_mem_addr_error && !o_mem_access_error;

  ram #(
    .DEPTH ( RAM_DEPTH )
  ) input_ram (
    .i_clk     ( i_clk ),
    .i_wr_en   ( ram_wr_en ),
    .i_wr_addr ( ram_addr ),
    .i_wr_data ( i_mem_wdata ),
    .i_rd_en   ( ram_rd_en ),
    .i_rd_addr ( ram_addr ),
    .o_rd_data ( o_mem_rdata )
  );

  matrix_compute compute (
    .i_clk                   ( i_clk ),
    .i_rst                   ( i_rst ),
    .i_srst                  ( 1'b0 ),
    .i_operand_data          ( o_mem_rdata ),
    .i_operand_load          ( i_operand_load ),
    .i_pe_en                 ( i_pe_en ),
    .i_clear                 ( i_clear ),
    .i_input_frac            ( i_input_frac ),
    .i_output_frac           ( i_output_frac ),
    .i_clip_en               ( i_clip_en ),
    .i_clip_low              ( {{16{i_clip_low[15]}}, i_clip_low} ),
    .i_clip_high             ( {{16{i_clip_high[15]}}, i_clip_high} ),
    .i_result_sel            ( i_fifo_pe_sel ),
    .o_result                ( fifo_wdata ),
    .o_result_clipped        ( ),
    .o_result_scale_overflow ( ),
    .o_pe_clipped            ( o_pe_clipped ),
    .o_pe_accum_overflow     ( o_pe_accum_overflow ),
    .o_pe_scale_overflow     ( o_pe_scale_overflow )
  );

  fifo #(
    .ADDR_W ( FIFO_ADDR_W )
  ) output_fifo (
    .i_clk       ( i_clk ),
    .i_rst       ( i_rst ),
    .i_srst      ( 1'b0 ),
    .i_wr_en     ( i_fifo_wr_req ),
    .i_rd_en     ( i_fifo_rd_req ),
    .i_data      ( fifo_wdata ),
    .o_data      ( o_fifo_rdata ),
    .o_rd_valid  ( o_fifo_rd_valid ),
    .o_full      ( o_fifo_full ),
    .o_empty     ( o_fifo_empty ),
    .o_count     ( fifo_words ),
    .o_overflow  ( o_fifo_overflow ),
    .o_underflow ( o_fifo_underflow )
  );

  assign o_fifo_count = {{(15-FIFO_ADDR_W){1'b0}}, fifo_words};
endmodule
