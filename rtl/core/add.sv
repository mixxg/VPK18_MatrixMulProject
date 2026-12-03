module add #(
  parameter int IN_W  = 32,
  parameter int OUT_W = IN_W + 1
)(
  input  logic signed [IN_W-1:0]      i_a,
  input  logic signed [IN_W-1:0]      i_b,
  output logic signed [OUT_W-1:0]     o_sum
);

  logic signed [IN_W:0] full_sum;

  assign full_sum = $signed({i_a[IN_W-1], i_a}) + $signed({i_b[IN_W-1], i_b});
  assign o_sum = full_sum;

endmodule
