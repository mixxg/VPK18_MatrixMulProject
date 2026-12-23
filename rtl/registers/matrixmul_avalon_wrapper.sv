module matrixmul_avalon_wrapper (
  input  logic                        i_clk,
  input  logic                        i_srst,
  avalon_mm_intf.agent io_avalon,

  output logic                        o_start, o_soft_reset, o_clear,
  output logic        [3:0]           o_pe_en,
  output logic                        o_clip_cnt_clr,
  output logic signed [31:0]          o_clip_low, o_clip_high,
  output logic        [3:0]           o_input_frac, o_output_frac,
  output logic                        o_clip_en,
  output logic        [7:0]           o_input_rows, o_input_cols, o_output_cols,
  output logic        [31:0]          o_mem_addr,
  output logic        [15:0]          o_mem_wdata,
  output logic                        o_mem_wr_req, o_mem_rd_req,
  output logic        [1:0]           o_mem_req_swmod,

  input  logic        [31:0]          i_version,
  input  logic                        i_version_we,

  input  logic                        i_busy, i_done, i_idle,
  input  logic        [3:0]           i_pe_working,
  input  logic                        i_fifo_empty, i_fifo_full,
  input  logic                        i_mem_busy, i_mem_done,
  input  logic                        i_status_we,

  input  logic        [3:0]           i_pe_accum_overflow,
  input  logic                        i_fifo_overflow, i_fifo_underflow,
  input  logic                        i_mem_addr_error, i_mem_access_error,
  input  logic                        i_config_error, i_scale_overflow,
  input  logic                        i_flag_we,

  input  logic        [31:0]          i_clip_counter,
  input  logic                        i_clip_counter_we,
  input  logic        [15:0]          i_fifo_count,
  input  logic                        i_fifo_count_we,

  input  logic        [15:0]          i_mem_rdata,
  input  logic                        i_mem_rdata_valid,
  input  logic        [15:0]          i_fifo_rdata,
  input  logic                        i_fifo_rd_valid
);
  matrixmul_map_pkg::matrixmul_map__in_t hwif_in;
  matrixmul_map_pkg::matrixmul_map__out_t hwif_out;

  matrixmul_map u_matrixmul_map (
    .clk     ( i_clk ),
    .rst    ( i_srst ),
    .avalon ( io_avalon ),
    .hwif_in    ( hwif_in ),
    .hwif_out    ( hwif_out )
  );

  assign o_start        = hwif_out.MATMUL_BLOCK.CTRL.start.value;
  assign o_soft_reset   = hwif_out.MATMUL_BLOCK.CTRL.rst.value;
  assign o_clear        = hwif_out.MATMUL_BLOCK.CTRL.clr.value;
  assign o_pe_en[0]     = hwif_out.MATMUL_BLOCK.CTRL.pe0_en.value;
  assign o_pe_en[1]     = hwif_out.MATMUL_BLOCK.CTRL.pe1_en.value;
  assign o_pe_en[2]     = hwif_out.MATMUL_BLOCK.CTRL.pe2_en.value;
  assign o_pe_en[3]     = hwif_out.MATMUL_BLOCK.CTRL.pe3_en.value;
  assign o_clip_cnt_clr = hwif_out.MATMUL_BLOCK.CTRL.clip_cnt_clr.value;
  assign o_clip_low     = hwif_out.MATMUL_BLOCK.CLIP_THRESHOLD_LOW.clip_low.value;
  assign o_clip_high    = hwif_out.MATMUL_BLOCK.CLIP_THRESHOLD_HIGH.clip_high.value;
  assign o_input_frac   = hwif_out.MATMUL_BLOCK.INT_FRAC_PART.input_frac.value;
  assign o_output_frac  = hwif_out.MATMUL_BLOCK.INT_FRAC_PART.output_frac.value;
  assign o_clip_en      = hwif_out.MATMUL_BLOCK.INT_FRAC_PART.clip_en.value;
  assign o_input_rows   = hwif_out.MATMUL_BLOCK.INPUT_OUTPUT.input_rows.value;
  assign o_input_cols   = hwif_out.MATMUL_BLOCK.INPUT_OUTPUT.input_cols.value;
  assign o_output_cols  = hwif_out.MATMUL_BLOCK.INPUT_OUTPUT.output_cols.value;
  assign o_mem_addr     = hwif_out.MATMUL_BLOCK.MEM_ADDR.mem_addr.value;
  assign o_mem_wdata    = hwif_out.MATMUL_BLOCK.MEM_WDATA.mem_wdata.value;
  assign o_mem_wr_req   = hwif_out.MATMUL_BLOCK.MEM_CTRL.mem_wr_req.value;
  assign o_mem_rd_req   = hwif_out.MATMUL_BLOCK.MEM_CTRL.mem_rd_req.value;

  assign o_mem_req_swmod[0] = hwif_out.MATMUL_BLOCK.MEM_CTRL.mem_wr_req.swmod;
  assign o_mem_req_swmod[1] = hwif_out.MATMUL_BLOCK.MEM_CTRL.mem_rd_req.swmod;

  assign hwif_in.MATMUL_BLOCK.VERSION.version.next = i_version;
  assign hwif_in.MATMUL_BLOCK.VERSION.version.we = i_version_we;

  assign hwif_in.MATMUL_BLOCK.STATUS.busy.next = i_busy;
  assign hwif_in.MATMUL_BLOCK.STATUS.busy.we = i_status_we;
  assign hwif_in.MATMUL_BLOCK.STATUS.done.next = i_done;
  assign hwif_in.MATMUL_BLOCK.STATUS.done.we = i_status_we;
  assign hwif_in.MATMUL_BLOCK.STATUS.idle.next = i_idle;
  assign hwif_in.MATMUL_BLOCK.STATUS.idle.we = i_status_we;
  assign hwif_in.MATMUL_BLOCK.STATUS.pe0_working.next = i_pe_working[0];
  assign hwif_in.MATMUL_BLOCK.STATUS.pe0_working.we = i_status_we;
  assign hwif_in.MATMUL_BLOCK.STATUS.pe1_working.next = i_pe_working[1];
  assign hwif_in.MATMUL_BLOCK.STATUS.pe1_working.we = i_status_we;
  assign hwif_in.MATMUL_BLOCK.STATUS.pe2_working.next = i_pe_working[2];
  assign hwif_in.MATMUL_BLOCK.STATUS.pe2_working.we = i_status_we;
  assign hwif_in.MATMUL_BLOCK.STATUS.pe3_working.next = i_pe_working[3];
  assign hwif_in.MATMUL_BLOCK.STATUS.pe3_working.we = i_status_we;
  assign hwif_in.MATMUL_BLOCK.STATUS.fifo_empty.next = i_fifo_empty;
  assign hwif_in.MATMUL_BLOCK.STATUS.fifo_empty.we = i_status_we;
  assign hwif_in.MATMUL_BLOCK.STATUS.fifo_full.next = i_fifo_full;
  assign hwif_in.MATMUL_BLOCK.STATUS.fifo_full.we = i_status_we;
  assign hwif_in.MATMUL_BLOCK.STATUS.mem_busy.next = i_mem_busy;
  assign hwif_in.MATMUL_BLOCK.STATUS.mem_busy.we = i_status_we;
  assign hwif_in.MATMUL_BLOCK.STATUS.mem_done.next = i_mem_done;
  assign hwif_in.MATMUL_BLOCK.STATUS.mem_done.we = i_status_we;

  assign hwif_in.MATMUL_BLOCK.FLAG.pe0_accum_overflow.next = i_pe_accum_overflow[0];
  assign hwif_in.MATMUL_BLOCK.FLAG.pe0_accum_overflow.we = i_flag_we;
  assign hwif_in.MATMUL_BLOCK.FLAG.pe1_accum_overflow.next = i_pe_accum_overflow[1];
  assign hwif_in.MATMUL_BLOCK.FLAG.pe1_accum_overflow.we = i_flag_we;
  assign hwif_in.MATMUL_BLOCK.FLAG.pe2_accum_overflow.next = i_pe_accum_overflow[2];
  assign hwif_in.MATMUL_BLOCK.FLAG.pe2_accum_overflow.we = i_flag_we;
  assign hwif_in.MATMUL_BLOCK.FLAG.pe3_accum_overflow.next = i_pe_accum_overflow[3];
  assign hwif_in.MATMUL_BLOCK.FLAG.pe3_accum_overflow.we = i_flag_we;
  assign hwif_in.MATMUL_BLOCK.FLAG.fifo_overflow.next = i_fifo_overflow;
  assign hwif_in.MATMUL_BLOCK.FLAG.fifo_overflow.we = i_flag_we;
  assign hwif_in.MATMUL_BLOCK.FLAG.fifo_underflow.next = i_fifo_underflow;
  assign hwif_in.MATMUL_BLOCK.FLAG.fifo_underflow.we = i_flag_we;
  assign hwif_in.MATMUL_BLOCK.FLAG.mem_addr_error.next = i_mem_addr_error;
  assign hwif_in.MATMUL_BLOCK.FLAG.mem_addr_error.we = i_flag_we;
  assign hwif_in.MATMUL_BLOCK.FLAG.mem_access_error.next = i_mem_access_error;
  assign hwif_in.MATMUL_BLOCK.FLAG.mem_access_error.we = i_flag_we;
  assign hwif_in.MATMUL_BLOCK.FLAG.config_error.next = i_config_error;
  assign hwif_in.MATMUL_BLOCK.FLAG.config_error.we = i_flag_we;
  assign hwif_in.MATMUL_BLOCK.FLAG.scale_overflow.next = i_scale_overflow;
  assign hwif_in.MATMUL_BLOCK.FLAG.scale_overflow.we = i_flag_we;

  assign hwif_in.MATMUL_BLOCK.CLIP_COUNTER.clip_counter_low.next = i_clip_counter[15:0];
  assign hwif_in.MATMUL_BLOCK.CLIP_COUNTER.clip_counter_low.we = i_clip_counter_we;
  assign hwif_in.MATMUL_BLOCK.CLIP_COUNTER.clip_counter_high.next = i_clip_counter[31:16];
  assign hwif_in.MATMUL_BLOCK.CLIP_COUNTER.clip_counter_high.we = i_clip_counter_we;

  assign hwif_in.MATMUL_BLOCK.FIFO_COUNTER.fifo_count.next = i_fifo_count;
  assign hwif_in.MATMUL_BLOCK.FIFO_COUNTER.fifo_count.we = i_fifo_count_we;

  assign hwif_in.MATMUL_BLOCK.MEM_RDATA.mem_rdata.next = i_mem_rdata;
  assign hwif_in.MATMUL_BLOCK.MEM_RDATA.mem_rdata.we = i_mem_rdata_valid;

  assign hwif_in.MATMUL_BLOCK.FIFO_DATA.fifo_rdata.next = i_fifo_rdata;
  assign hwif_in.MATMUL_BLOCK.FIFO_DATA.fifo_rdata.we = i_fifo_rd_valid;
endmodule
