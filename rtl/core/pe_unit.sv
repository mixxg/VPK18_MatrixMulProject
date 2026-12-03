module pe_unit (
  input  logic                        i_clk,
  input  logic                        i_rst,
  input  logic                        i_srst,
  input  logic                        i_en,
  input  logic                        i_clear,
  input  logic signed [15:0]          i_a0, i_a1, i_b0, i_b1,
  input  logic        [3:0]           i_input_frac, i_output_frac,
  input  logic                        i_clip_en,
  input  logic signed [15:0]          i_clip_low, i_clip_high,
  output logic signed [15:0]          o_result,
  output logic                        o_clipped,
  output logic                        o_accum_overflow,
  output logic                        o_scale_overflow
);
  logic signed [31:0] p0, p1;
  logic signed [32:0] sum;
  logic signed [47:0] accum;
  logic        [3:0]  left_shift;
  logic signed [47:0] rounded, low_extended, high_extended;

  mult mul0 (
    .i_a       ( i_a0 ),
    .i_b       ( i_b0 ),
    .o_product ( p0 )
  );
  mult mul1 (
    .i_a       ( i_a1 ),
    .i_b       ( i_b1 ),
    .o_product ( p1 )
  );
  add add_products (
    .i_a   ( p0 ),
    .i_b   ( p1 ),
    .o_sum ( sum )
  );
  acc accumulator (
    .i_clk      ( i_clk ),
    .i_rst      ( i_rst ),
    .i_srst     ( i_srst ),
    .i_en       ( i_en ),
    .i_clear    ( i_clear ),
    .i_data     ( sum ),
    .o_accum    ( accum ),
    .o_overflow ( o_accum_overflow )
  );

  round round_accum (
    .i_data        ( accum ),
    .i_input_frac  ( i_input_frac ),
    .i_output_frac ( i_output_frac ),
    .o_data        ( rounded ),
    .o_left_shift  ( left_shift )
  );

  assign low_extended = $signed({{32{i_clip_low[15]}}, i_clip_low});
  assign high_extended = $signed({{32{i_clip_high[15]}}, i_clip_high});

  clip clip_result (
    .i_data           ( rounded ),
    .i_threshold_min  ( low_extended ),
    .i_threshold_max  ( high_extended ),
    .i_left_shift     ( left_shift ),
    .i_enable         ( i_clip_en ),
    .o_data           ( o_result ),
    .o_clipped        ( o_clipped ),
    .o_scale_overflow ( o_scale_overflow )
  );
endmodule
