module matrix_compute (
  input  logic                        i_clk,
  input  logic                        i_rst,
  input  logic                        i_srst,
  input  logic        [15:0]          i_operand_data,
  input  logic        [7:0]           i_operand_load,
  input  logic        [3:0]           i_pe_en,
  input  logic                        i_clear,
  input  logic        [3:0]           i_input_frac, i_output_frac,
  input  logic                        i_clip_en,
  input  logic signed [31:0]          i_clip_low, i_clip_high,
  input  logic        [1:0]           i_result_sel,
  output logic        [15:0]          o_result,
  output logic                        o_result_clipped, o_result_scale_overflow,
  output logic        [3:0]           o_pe_clipped, o_pe_accum_overflow, o_pe_scale_overflow
);
  localparam logic signed [31:0] CLIP_MIN = -32768;
  localparam logic signed [31:0] CLIP_MAX = 32767;

  logic signed [15:0] core_clip_low, core_clip_high;
  logic signed [15:0] operands [0:7];
  logic signed [15:0] a11, a12, a21, a22, b11, b12, b21, b22;
  logic signed [15:0] c11, c12, c21, c22;

  // Each i_operand_load bit enables one operand register.
  genvar slot;
  generate
    for( slot = 0; slot < 8; slot++ ) begin : gen_operand
      always_ff @( posedge i_clk or posedge i_rst ) begin
        if( i_rst ) operands[slot] <= '0;
        else if( i_srst ) operands[slot] <= '0;
        else if( i_operand_load[slot] ) operands[slot] <= i_operand_data;
      end
    end
  endgenerate

  assign {a11, a12, a21, a22} = {operands[0], operands[1], operands[2], operands[3]};
  assign {b11, b12, b21, b22} = {operands[4], operands[5], operands[6], operands[7]};

  clip #(
    .INPUT_W ( 32 )
  ) limit_low (
    .i_data           ( i_clip_low ),
    .i_threshold_min  ( CLIP_MIN ),
    .i_threshold_max  ( CLIP_MAX ),
    .i_left_shift     ( 4'd0 ),
    .i_enable         ( 1'b1 ),
    .o_data           ( core_clip_low ),
    .o_clipped        ( ),
    .o_scale_overflow ( )
  );
  clip #(
    .INPUT_W ( 32 )
  ) limit_high (
    .i_data           ( i_clip_high ),
    .i_threshold_min  ( CLIP_MIN ),
    .i_threshold_max  ( CLIP_MAX ),
    .i_left_shift     ( 4'd0 ),
    .i_enable         ( 1'b1 ),
    .o_data           ( core_clip_high ),
    .o_clipped        ( ),
    .o_scale_overflow ( )
  );

  pe_unit pe1 (
    .i_clk            ( i_clk ),
    .i_rst            ( i_rst ),
    .i_srst           ( i_srst ),
    .i_en             ( i_pe_en[0] ),
    .i_clear          ( i_clear ),
    .i_a0             ( a11 ),
    .i_b0             ( b11 ),
    .i_a1             ( a12 ),
    .i_b1             ( b21 ),
    .i_input_frac     ( i_input_frac ),
    .i_output_frac    ( i_output_frac ),
    .i_clip_en        ( i_clip_en ),
    .i_clip_low       ( core_clip_low ),
    .i_clip_high      ( core_clip_high ),
    .o_result         ( c11 ),
    .o_clipped        ( o_pe_clipped[0] ),
    .o_accum_overflow ( o_pe_accum_overflow[0] ),
    .o_scale_overflow ( o_pe_scale_overflow[0] )
  );

  pe_unit pe2 (
    .i_clk            ( i_clk ),
    .i_rst            ( i_rst ),
    .i_srst           ( i_srst ),
    .i_en             ( i_pe_en[1] ),
    .i_clear          ( i_clear ),
    .i_a0             ( a11 ),
    .i_b0             ( b12 ),
    .i_a1             ( a12 ),
    .i_b1             ( b22 ),
    .i_input_frac     ( i_input_frac ),
    .i_output_frac    ( i_output_frac ),
    .i_clip_en        ( i_clip_en ),
    .i_clip_low       ( core_clip_low ),
    .i_clip_high      ( core_clip_high ),
    .o_result         ( c12 ),
    .o_clipped        ( o_pe_clipped[1] ),
    .o_accum_overflow ( o_pe_accum_overflow[1] ),
    .o_scale_overflow ( o_pe_scale_overflow[1] )
  );

  pe_unit pe3 (
    .i_clk            ( i_clk ),
    .i_rst            ( i_rst ),
    .i_srst           ( i_srst ),
    .i_en             ( i_pe_en[2] ),
    .i_clear          ( i_clear ),
    .i_a0             ( a21 ),
    .i_b0             ( b11 ),
    .i_a1             ( a22 ),
    .i_b1             ( b21 ),
    .i_input_frac     ( i_input_frac ),
    .i_output_frac    ( i_output_frac ),
    .i_clip_en        ( i_clip_en ),
    .i_clip_low       ( core_clip_low ),
    .i_clip_high      ( core_clip_high ),
    .o_result         ( c21 ),
    .o_clipped        ( o_pe_clipped[2] ),
    .o_accum_overflow ( o_pe_accum_overflow[2] ),
    .o_scale_overflow ( o_pe_scale_overflow[2] )
  );

  pe_unit pe4 (
    .i_clk            ( i_clk ),
    .i_rst            ( i_rst ),
    .i_srst           ( i_srst ),
    .i_en             ( i_pe_en[3] ),
    .i_clear          ( i_clear ),
    .i_a0             ( a21 ),
    .i_b0             ( b12 ),
    .i_a1             ( a22 ),
    .i_b1             ( b22 ),
    .i_input_frac     ( i_input_frac ),
    .i_output_frac    ( i_output_frac ),
    .i_clip_en        ( i_clip_en ),
    .i_clip_low       ( core_clip_low ),
    .i_clip_high      ( core_clip_high ),
    .o_result         ( c22 ),
    .o_clipped        ( o_pe_clipped[3] ),
    .o_accum_overflow ( o_pe_accum_overflow[3] ),
    .o_scale_overflow ( o_pe_scale_overflow[3] )
  );

  always_comb begin
    case( i_result_sel )
      2'd0: {o_result, o_result_clipped, o_result_scale_overflow} = {c11, o_pe_clipped[0], o_pe_scale_overflow[0]};
      2'd1: {o_result, o_result_clipped, o_result_scale_overflow} = {c12, o_pe_clipped[1], o_pe_scale_overflow[1]};
      2'd2: {o_result, o_result_clipped, o_result_scale_overflow} = {c21, o_pe_clipped[2], o_pe_scale_overflow[2]};
      2'd3: {o_result, o_result_clipped, o_result_scale_overflow} = {c22, o_pe_clipped[3], o_pe_scale_overflow[3]};
      default: {o_result, o_result_clipped, o_result_scale_overflow} = 'x;
    endcase
  end
endmodule
