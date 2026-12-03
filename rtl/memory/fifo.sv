module fifo #(
  parameter int DATA_W = 16,
  parameter int ADDR_W = 10  // FIFO depth is 2**ADDR_W
)(
  input  logic                        i_clk,
  input  logic                        i_rst,
  input  logic                        i_srst,
  input  logic                        i_wr_en,
  input  logic                        i_rd_en,
  input  logic        [DATA_W-1:0]    i_data,
  output logic        [DATA_W-1:0]    o_data,
  output logic                        o_rd_valid,
  output logic                        o_full,
  output logic                        o_empty,
  output logic        [ADDR_W:0]      o_count,
  output logic                        o_overflow,
  output logic                        o_underflow
);
  logic [ADDR_W:0] wr_ptr, rd_ptr;
  logic write_word, read_word;

  assign o_count = wr_ptr - rd_ptr;
  assign o_empty = (wr_ptr == rd_ptr);
  assign o_full = (wr_ptr[ADDR_W] != rd_ptr[ADDR_W]) &&
         (wr_ptr[ADDR_W-1:0] == rd_ptr[ADDR_W-1:0]);
  assign write_word = !i_rst && !i_srst && i_wr_en && !o_full;
  assign read_word = !i_rst && !i_srst && i_rd_en && !o_empty;
  assign o_overflow = !i_rst && !i_srst && i_wr_en && o_full;
  assign o_underflow = !i_rst && !i_srst && i_rd_en && o_empty;

  always_ff @( posedge i_clk or posedge i_rst ) begin
    if( i_rst ) wr_ptr <= '0;
    else if( i_srst ) wr_ptr <= '0;
    else if( write_word ) wr_ptr <= wr_ptr + 1'b1;
  end

  always_ff @( posedge i_clk or posedge i_rst ) begin
    if( i_rst ) rd_ptr <= '0;
    else if( i_srst ) rd_ptr <= '0;
    else if( read_word ) rd_ptr <= rd_ptr + 1'b1;
  end

  always_ff @( posedge i_clk or posedge i_rst ) begin
    if( i_rst ) o_rd_valid <= 1'b0;
    else if( i_srst ) o_rd_valid <= 1'b0;
    else o_rd_valid <= read_word;
  end

  ram #(
    .DATA_W ( DATA_W ),
    .DEPTH  ( 2**ADDR_W )
  ) storage (
    .i_clk     ( i_clk ),
    .i_wr_en   ( write_word ),
    .i_wr_addr ( wr_ptr[ADDR_W-1:0] ),
    .i_wr_data ( i_data ),
    .i_rd_en   ( read_word ),
    .i_rd_addr ( rd_ptr[ADDR_W-1:0] ),
    .o_rd_data ( o_data )
  );
endmodule
