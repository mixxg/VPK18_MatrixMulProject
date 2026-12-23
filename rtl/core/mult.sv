module mult #(
  parameter int IN_W  = 16,     
  parameter int OUT_W = 2 * IN_W
)(
  input  logic signed [IN_W-1:0]      i_a,
  input  logic signed [IN_W-1:0]      i_b,
  output logic signed [OUT_W-1:0]     o_product
);

  logic signed [(2*IN_W)-1:0] full_product;

  assign full_product = i_a * i_b;
  assign o_product = full_product;

endmodule
