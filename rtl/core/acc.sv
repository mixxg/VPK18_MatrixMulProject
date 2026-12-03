module acc #(
  parameter int IN_W  = 33,
  parameter int OUT_W = 48
)(
  input  logic                        i_clk,
  input  logic                        i_rst,
  input  logic                        i_srst,
  input  logic                        i_en,
  input  logic                        i_clear,
  input  logic signed [IN_W-1:0]      i_data,
  output logic signed [OUT_W-1:0]     o_accum,
  output logic                        o_overflow
);
  logic signed [OUT_W:0] sum;
  logic signed [OUT_W-1:0] next_acc;

  logic signed [OUT_W:0] data_extended;

  assign data_extended = i_data;
  assign sum = $signed({o_accum[OUT_W-1], o_accum}) + data_extended;
  assign o_overflow = !i_rst && !i_srst && i_en && !i_clear && (sum[OUT_W] != sum[OUT_W-1]);

  always_comb begin
    case( i_clear )
      1'b0: next_acc = sum[OUT_W-1:0];
      1'b1: next_acc = '0;
      default: next_acc = 'x;
    endcase
  end

  always_ff @( posedge i_clk or posedge i_rst ) begin
    if( i_rst ) o_accum <= '0;
    else if( i_srst ) o_accum <= '0;
    else if( i_en || i_clear ) o_accum <= next_acc;
  end
endmodule
