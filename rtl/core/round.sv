module round #(
  parameter int INPUT_W  = 48,
  parameter int OUTPUT_W = 48
)(
  input  logic signed [INPUT_W-1:0]   i_data,
  input  logic        [3:0]           i_input_frac, i_output_frac,
  output logic signed [OUTPUT_W-1:0]  o_data,
  output logic        [3:0]           o_left_shift
);
  logic signed [5:0] shift, left_distance;
  logic        [4:0] right_shift;
  logic signed [INPUT_W:0] shifted;
  logic signed [OUTPUT_W-1:0] integer_part;
  logic signed [OUTPUT_W-1:0] increment;

  // Product has twice as many fractional bits as its operand.
  assign shift = $signed({1'b0, i_input_frac, 1'b0}) - $signed({2'b0, i_output_frac});
  assign left_distance = -shift;

  // Clip applies the left shift with extra bits before clipping.
  always_comb begin
    case( shift[5] )
      1'b0: {o_left_shift, right_shift} = {4'b0, shift[4:0]};
      1'b1: {o_left_shift, right_shift} = {left_distance[3:0], 5'b0};
      default: {o_left_shift, right_shift} = 'x;
    endcase
  end

  // The extra bit retains the first discarded bit. Ties round toward positive infinity.
  assign shifted = $signed({i_data, 1'b0}) >>> right_shift;
  assign integer_part = $signed(shifted[INPUT_W:1]);
  assign increment = $signed({{(OUTPUT_W-1){1'b0}}, shifted[0]});
  assign o_data = integer_part + increment;
endmodule
