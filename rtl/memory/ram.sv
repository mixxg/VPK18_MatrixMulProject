module ram #(
  parameter int DATA_W = 16,
  parameter int DEPTH  = 4096,
  parameter int ADDR_W = (DEPTH > 1) ? $clog2(DEPTH) : 1
)(
  input  logic                        i_clk,
  input  logic                        i_wr_en,
  input  logic        [ADDR_W-1:0]    i_wr_addr,
  input  logic        [DATA_W-1:0]    i_wr_data,
  input  logic                        i_rd_en,
  input  logic        [ADDR_W-1:0]    i_rd_addr,
  output logic        [DATA_W-1:0]    o_rd_data
);
  // Keep the memory contents and read data across reset to infer block RAM.
  // Both callers prevent simultaneous reads and writes to the same address.
  (* ramstyle = "no_rw_check" *) logic [DATA_W-1:0] mem [0:DEPTH-1];

  always_ff @( posedge i_clk ) begin
    if( i_wr_en ) mem[i_wr_addr] <= i_wr_data;
  end

  always_ff @( posedge i_clk ) begin
    if( i_rd_en ) o_rd_data <= mem[i_rd_addr];
  end
endmodule
