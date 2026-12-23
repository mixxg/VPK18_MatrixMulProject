module matrix_engine #(
  parameter int RAM_DEPTH = 4096,
  parameter int ADDR_W = (RAM_DEPTH > 1) ? $clog2(RAM_DEPTH) : 1
)(
  input  logic               i_clk, i_rst, i_srst,
  input  logic               i_start, i_clear,
  input  logic        [7:0]  i_input_rows, i_input_cols, i_output_cols,
  input  logic        [3:0]  i_pe_en, i_input_frac, i_output_frac,
  input  logic               i_clip_en,
  input  logic signed [31:0] i_clip_low, i_clip_high,

  output logic               o_ram_read,
  output logic [ADDR_W-1:0]  o_ram_addr,
  input  logic [15:0]        i_ram_data,
  input  logic               i_fifo_full,
  output logic               o_fifo_write,
  output logic [15:0]        o_fifo_data,

  output logic               o_busy, o_done, o_config_error,
  output logic [3:0]         o_pe_active, o_pe_accum_overflow,
  output logic               o_clipped, o_scale_overflow
);
  logic [7:0] rows, inner, cols, row_idx, col_idx, k_idx;
  logic [3:0] phase, pe_en, input_frac, output_frac, valid_pe;
  logic signed [31:0] clip_low, clip_high;
  logic clip_en, busy, done, start, second_row, second_col, second_k;
  logic last_row, last_col, last_k, valid_word, zero_word, emit, advance;
  logic [16:0] a_size, input_size, b_base, a_addr, b_addr, read_addr;
  logic [7:0] operand_load;
  logic [1:0] result_sel;

  // A and B are consecutive row-major arrays. Their sum needs 17 bits.
  assign a_size = i_input_rows * i_input_cols;
  assign input_size = a_size + i_input_cols * i_output_cols;
  assign o_config_error = !i_rst && !i_srst && i_start &&
                          (busy || (i_input_rows == 0) || (i_input_cols == 0) ||
                           (i_output_cols == 0) || (input_size > RAM_DEPTH) ||
                           (i_clip_en && (i_clip_low > i_clip_high)));
  assign start = i_start && !i_rst && !i_srst && !o_config_error;
  assign o_busy = busy || start;
  assign o_done = done && !i_start;

  // Capture the complete job configuration on START.
  always_ff @( posedge i_clk ) begin
    if( start ) begin
      rows        <= i_input_rows;
      inner       <= i_input_cols;
      cols        <= i_output_cols;
      b_base      <= a_size;
      pe_en       <= i_pe_en;
      input_frac  <= i_input_frac;
      output_frac <= i_output_frac;
      clip_en     <= i_clip_en;
      clip_low    <= i_clip_low;
      clip_high   <= i_clip_high;
    end
  end

  assign second_row = (row_idx + 9'd1 < rows);
  assign second_col = (col_idx + 9'd1 < cols);
  assign second_k   = (k_idx + 9'd1 < inner);
  assign last_row   = (row_idx + 9'd2 >= rows);
  assign last_col   = (col_idx + 9'd2 >= cols);
  assign last_k     = (k_idx + 9'd2 >= inner);
  assign valid_pe   = {second_row && second_col, second_row, second_col, 1'b1};

  // Fetch two rows of A and two columns of B for each pair of inner products.
  assign a_addr = row_idx * inner + k_idx;
  assign b_addr = b_base + k_idx * cols + col_idx;
  always_comb begin
    case( phase )
      4'd0: begin read_addr = a_addr;                valid_word = 1'b1;                   end
      4'd1: begin read_addr = a_addr + 1'b1;         valid_word = second_k;               end
      4'd2: begin read_addr = a_addr + inner;        valid_word = second_row;             end
      4'd3: begin read_addr = a_addr + inner + 1'b1; valid_word = second_row && second_k; end
      4'd4: begin read_addr = b_addr;                valid_word = 1'b1;                   end
      4'd5: begin read_addr = b_addr + 1'b1;         valid_word = second_col;             end
      4'd6: begin read_addr = b_addr + cols;         valid_word = second_k;               end
      4'd7: begin read_addr = b_addr + cols + 1'b1;  valid_word = second_k && second_col; end
      default: begin read_addr = '0; valid_word = 1'b0; end
    endcase
  end

  assign o_ram_read = busy && valid_word && !i_srst;
  assign o_ram_addr = read_addr[ADDR_W-1:0];

  // Match the synchronous RAM latency. Explicitly overwrite missing operands with zero.
  always_ff @( posedge i_clk or posedge i_rst ) begin
    if( i_rst ) begin
      operand_load <= '0;
      zero_word <= 1'b0;
    end
    else begin
      operand_load <= (busy && !i_srst && phase < 8) ? (8'b1 << phase) : '0;
      zero_word <= !valid_word;
    end
  end

  assign o_pe_active = (busy && !i_srst && phase == 9) ? (pe_en & valid_pe) : '0;
  assign result_sel = phase[1:0] - 2'd2;
  assign emit = (phase >= 10) && valid_pe[result_sel];
  assign advance = !emit || !i_fifo_full;
  assign o_fifo_write = busy && !i_srst && emit && !i_fifo_full;

  // Phases 0..8 load operands, 9 accumulates, 10..13 emit a tile in PE order.
  // Hold all indices while a valid result is waiting for FIFO space.
  always_ff @( posedge i_clk or posedge i_rst ) begin
    if( i_rst ) begin
      busy <= 1'b0;
      done <= 1'b0;
      phase <= '0;
      row_idx <= '0;
      col_idx <= '0;
      k_idx <= '0;
    end
    else if( i_srst || (!busy && i_start) ) begin
      busy <= start;
      done <= 1'b0;
      phase <= '0;
      row_idx <= '0;
      col_idx <= '0;
      k_idx <= '0;
    end
    else if( busy && advance ) begin
      if( phase == 9 && !last_k ) begin
        phase <= '0;
        k_idx <= k_idx + 8'd2;
      end
      else if( phase == 13 ) begin
        phase <= '0;
        k_idx <= '0;
        if( !last_col ) col_idx <= col_idx + 8'd2;
        else if( !last_row ) begin
          col_idx <= '0;
          row_idx <= row_idx + 8'd2;
        end
        else begin
          busy <= 1'b0;
          done <= 1'b1;
        end
      end
      else phase <= phase + 1'b1;
    end
  end

  matrix_compute compute (
    .i_clk                   ( i_clk ),
    .i_rst                   ( i_rst ),
    .i_srst                  ( i_srst ),
    .i_operand_data          ( zero_word ? 16'd0 : i_ram_data ),
    .i_operand_load          ( operand_load ),
    .i_pe_en                 ( o_pe_active ),
    .i_clear                 ( i_clear || (busy && phase == 0 && k_idx == 0) ),
    .i_input_frac            ( input_frac ),
    .i_output_frac           ( output_frac ),
    .i_clip_en               ( clip_en ),
    .i_clip_low              ( clip_low ),
    .i_clip_high             ( clip_high ),
    .i_result_sel            ( result_sel ),
    .o_result                ( o_fifo_data ),
    .o_result_clipped        ( o_clipped ),
    .o_result_scale_overflow ( o_scale_overflow ),
    .o_pe_clipped            ( ),
    .o_pe_accum_overflow     ( o_pe_accum_overflow ),
    .o_pe_scale_overflow     ( )
  );
endmodule
