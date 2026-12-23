module clip #(
  parameter int INPUT_W      = 48,
  parameter int OUTPUT_W     = 16,
  parameter int LEFT_SHIFT_W = 4
)(
  input  logic signed [INPUT_W-1:0]   i_data,
  input  logic signed [INPUT_W-1:0]   i_threshold_max,
  input  logic signed [INPUT_W-1:0]   i_threshold_min,
  input  logic        [LEFT_SHIFT_W-1:0] i_left_shift,
  input  logic                        i_enable,
  output logic signed [OUTPUT_W-1:0]  o_data,
  output logic                        o_clipped,
  output logic                        o_scale_overflow
);
  localparam int MAX_LEFT_SHIFT = (2**LEFT_SHIFT_W) - 1;
  localparam int SCALE_W = INPUT_W + MAX_LEFT_SHIFT;
  localparam logic signed [SCALE_W-1:0] RESULT_MIN =
    {{(SCALE_W-OUTPUT_W+1){1'b1}}, {(OUTPUT_W-1){1'b0}}};
  localparam logic signed [SCALE_W-1:0] RESULT_MAX =
    {{(SCALE_W-OUTPUT_W+1){1'b0}}, {(OUTPUT_W-1){1'b1}}};

  logic signed [SCALE_W-1:0] extended_data, scaled, threshold_max, threshold_min;
  logic gt_max, lt_min;

  // Widen the rounded value only for the left shift.
  assign extended_data = $signed({{MAX_LEFT_SHIFT{i_data[INPUT_W-1]}}, i_data});
  assign threshold_max = $signed({{MAX_LEFT_SHIFT{i_threshold_max[INPUT_W-1]}}, i_threshold_max});
  assign threshold_min = $signed({{MAX_LEFT_SHIFT{i_threshold_min[INPUT_W-1]}}, i_threshold_min});
  assign scaled = extended_data <<< i_left_shift;
  assign gt_max = i_enable && (scaled > threshold_max);
  assign lt_min = i_enable && (scaled < threshold_min);
  assign o_clipped = gt_max || lt_min;
  assign o_scale_overflow = (scaled < RESULT_MIN) || (scaled > RESULT_MAX);

  always_comb begin
    case( {lt_min, gt_max} )
      2'b00: o_data = scaled[OUTPUT_W-1:0];
      2'b01: o_data = i_threshold_max[OUTPUT_W-1:0];
      2'b10, 2'b11: o_data = i_threshold_min[OUTPUT_W-1:0];
      default: o_data = 'x;
    endcase
  end
endmodule
