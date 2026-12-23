module matrix_accel_top #(
  parameter int RAM_DEPTH   = 4096,
  parameter int FIFO_ADDR_W = 10
)(
  input  logic                        i_clk,
  input  logic                        i_rst,
  input  logic                        i_avalon_read,
  input  logic                        i_avalon_write,
  input  logic        [15:0]          i_avalon_address,
  input  logic        [31:0]          i_avalon_writedata,
  input  logic        [3:0]           i_avalon_byteenable,
  output logic                        o_avalon_waitrequest,
  output logic                        o_avalon_readdatavalid,
  output logic                        o_avalon_writeresponsevalid,
  output logic        [31:0]          o_avalon_readdata,
  output logic        [1:0]           o_avalon_response
);
  avalon_mm_intf #(.DATA_WIDTH(32), .ADDR_WIDTH(16)) avalon_if();

  localparam int RAM_ADDR_W = (RAM_DEPTH > 1) ? $clog2(RAM_DEPTH) : 1;

  logic [7:0] input_rows, input_cols, output_cols;
  logic [RAM_ADDR_W-1:0] compute_addr;
  logic job_busy, job_done, load_ram, write_result, version_we;
  logic fifo_read, fifo_wait, fifo_ready, fifo_pop, status_wait;
  logic core_run, start_req, core_srst, clear, clip_cnt_clr;
  logic [3:0] pe_en, pe_active;
  logic [3:0] input_frac, output_frac;
  logic clip_en, config_error;
  logic signed [31:0] clip_low, clip_high;

  logic [31:0] mem_addr;
  logic [15:0] mem_wdata, mem_rdata;
  logic mem_wr_req, mem_rd_req, mem_req, mem_busy, mem_done;
  logic [1:0] mem_req_swmod;
  logic [RAM_ADDR_W-1:0] ram_addr;
  logic ram_rd_en, ram_wr_en;
  logic mem_pending, mem_done_q, mem_rdata_valid;
  logic mem_addr_error, mem_access_error;

  logic [3:0] pe_accum_overflow;
  logic [15:0] fifo_wdata, fifo_count, fifo_rdata;
  logic [FIFO_ADDR_W:0] fifo_words;
  logic fifo_empty, fifo_full, fifo_rd_valid, fifo_overflow, fifo_underflow;
  logic clipped_result, selected_scale_overflow, scale_overflow, clip_event, flag_we;
  logic [31:0] clip_counter, clip_counter_next;

  assign core_run = !(i_rst || core_srst);
  // FIFO_DATA is a word address. Hold the request until the register has captured RAM data.
  assign fifo_read = i_avalon_read && (i_avalon_address == 16'd14);
  assign fifo_wait = fifo_read && core_run && !fifo_ready;
  assign fifo_pop = fifo_wait && !fifo_rd_valid;

  always_ff @( posedge i_clk or posedge i_rst ) begin
    if( i_rst ) fifo_ready <= 1'b0;
    else if( core_srst ) fifo_ready <= 1'b0;
    else fifo_ready <= fifo_rd_valid || (fifo_wait && fifo_empty);
  end

  // STATUS still contains the previous done bit on the first cycle after START.
  assign status_wait = i_avalon_read && (i_avalon_address == 16'd2) && start_req;
  assign avalon_if.read = i_avalon_read && !fifo_wait && !status_wait;
  assign avalon_if.write = i_avalon_write;
  assign avalon_if.address = i_avalon_address;
  assign avalon_if.writedata = i_avalon_writedata;
  assign avalon_if.byteenable = i_avalon_byteenable;
  assign o_avalon_waitrequest = avalon_if.waitrequest || fifo_wait || status_wait;
  assign o_avalon_readdatavalid = avalon_if.readdatavalid;
  assign o_avalon_writeresponsevalid = avalon_if.writeresponsevalid;
  assign o_avalon_readdata = avalon_if.readdata;
  assign o_avalon_response = avalon_if.response;

  always_ff @( posedge i_clk or posedge i_rst ) begin
    if( i_rst ) version_we <= 1'b1;
    else version_we <= 1'b0;
  end

  assign mem_req = !i_rst && (mem_wr_req || mem_rd_req);
  assign mem_addr_error = mem_req && (mem_addr >= RAM_DEPTH);
  assign mem_access_error = mem_req && ((mem_rd_req && mem_wr_req) || job_busy);
  assign ram_addr = load_ram ? compute_addr : mem_addr[RAM_ADDR_W-1:0];
  assign ram_rd_en = load_ram || (mem_req && mem_rd_req && !mem_addr_error && !mem_access_error);
  assign ram_wr_en = mem_req && mem_wr_req && !mem_addr_error && !mem_access_error;

  ram #(
    .DEPTH ( RAM_DEPTH )
  ) input_ram (
    .i_clk     ( i_clk ),
    .i_wr_en   ( ram_wr_en ),
    .i_wr_addr ( ram_addr ),
    .i_wr_data ( mem_wdata ),
    .i_rd_en   ( ram_rd_en ),
    .i_rd_addr ( ram_addr ),
    .o_rd_data ( mem_rdata )
  );

  matrix_engine #(
    .RAM_DEPTH ( RAM_DEPTH )
  ) engine (
    .i_clk               ( i_clk ),
    .i_rst               ( i_rst ),
    .i_srst              ( core_srst ),
    .i_start             ( start_req ),
    .i_clear             ( clear ),
    .i_input_rows        ( input_rows ),
    .i_input_cols        ( input_cols ),
    .i_output_cols       ( output_cols ),
    .i_pe_en             ( pe_en ),
    .i_input_frac        ( input_frac ),
    .i_output_frac       ( output_frac ),
    .i_clip_en           ( clip_en ),
    .i_clip_low          ( clip_low ),
    .i_clip_high         ( clip_high ),
    .o_ram_read          ( load_ram ),
    .o_ram_addr          ( compute_addr ),
    .i_ram_data          ( mem_rdata ),
    .i_fifo_full         ( fifo_full ),
    .o_fifo_write        ( write_result ),
    .o_fifo_data         ( fifo_wdata ),
    .o_busy              ( job_busy ),
    .o_done              ( job_done ),
    .o_config_error      ( config_error ),
    .o_pe_active         ( pe_active ),
    .o_pe_accum_overflow ( pe_accum_overflow ),
    .o_clipped           ( clipped_result ),
    .o_scale_overflow    ( selected_scale_overflow )
  );

  fifo #(
    .ADDR_W ( FIFO_ADDR_W )
  ) output_fifo (
    .i_clk       ( i_clk ),
    .i_rst       ( i_rst ),
    .i_srst      ( core_srst ),
    .i_wr_en     ( write_result ),
    .i_rd_en     ( fifo_pop ),
    .i_data      ( fifo_wdata ),
    .o_data      ( fifo_rdata ),
    .o_rd_valid  ( fifo_rd_valid ),
    .o_full      ( fifo_full ),
    .o_empty     ( fifo_empty ),
    .o_count     ( fifo_words ),
    .o_overflow  ( fifo_overflow ),
    .o_underflow ( fifo_underflow )
  );

  assign fifo_count = core_run ? {{(15-FIFO_ADDR_W){1'b0}}, fifo_words} : '0;

  // RAM transfers remain available while CTRL.rst holds the compute path in reset.
  assign mem_busy = !i_rst && (mem_req || (|(mem_req_swmod & i_avalon_writedata[1:0])));
  assign mem_done = !i_rst && !mem_busy && (mem_pending || mem_done_q);

  // RAM data becomes valid after the edge that accepts the read.
  always_ff @( posedge i_clk or posedge i_rst ) begin
    if( i_rst ) mem_rdata_valid <= 1'b0;
    else mem_rdata_valid <= ram_rd_en && !load_ram;
  end

  always_ff @( posedge i_clk or posedge i_rst ) begin
    if( i_rst ) mem_pending <= 1'b0;
    else mem_pending <= mem_req;
  end

  always_ff @( posedge i_clk or posedge i_rst ) begin
    if( i_rst ) mem_done_q <= 1'b0;
    else if( mem_busy ) mem_done_q <= 1'b0;
    else if( mem_pending ) mem_done_q <= 1'b1;
  end

  assign scale_overflow = write_result && selected_scale_overflow;
  assign clip_event = write_result && clipped_result;

  always_comb begin
    case( {!core_run || clip_cnt_clr, clip_event} )
      2'b01: clip_counter_next = clip_counter + 32'd1;
      2'b10, 2'b11: clip_counter_next = '0;
      default: clip_counter_next = clip_counter;
    endcase
  end

  always_ff @( posedge i_clk or posedge i_rst ) begin
    if( i_rst ) clip_counter <= '0;
    else if( core_srst ) clip_counter <= '0;
    else clip_counter <= clip_counter_next;
  end

  // FLAG holds the latest hardware error flags until an update or reset.
  assign flag_we = !core_run || (|pe_accum_overflow) || fifo_overflow || fifo_underflow ||
          mem_addr_error || mem_access_error || config_error || scale_overflow;

  matrixmul_avalon_wrapper registers (
    .i_clk               ( i_clk ),
    .i_srst              ( i_rst ),
    .io_avalon           ( avalon_if ),
    .o_start             ( start_req ),
    .o_soft_reset        ( core_srst ),
    .o_clear             ( clear ),
    .o_pe_en             ( pe_en ),
    .o_clip_cnt_clr      ( clip_cnt_clr ),
    .o_clip_low          ( clip_low ),
    .o_clip_high         ( clip_high ),
    .o_input_frac        ( input_frac ),
    .o_output_frac       ( output_frac ),
    .o_clip_en           ( clip_en ),
    .o_input_rows        ( input_rows ),
    .o_input_cols        ( input_cols ),
    .o_output_cols       ( output_cols ),
    .o_mem_addr          ( mem_addr ),
    .o_mem_wdata         ( mem_wdata ),
    .o_mem_wr_req        ( mem_wr_req ),
    .o_mem_rd_req        ( mem_rd_req ),
    .o_mem_req_swmod     ( mem_req_swmod ),
    .i_version           ( 32'h00010000 ),
    .i_version_we        ( version_we ),
    .i_busy              ( core_run && job_busy ),
    .i_done              ( core_run && job_done ),
    .i_idle              ( !core_run || !job_busy ),
    .i_pe_working        ( pe_active ),
    .i_fifo_empty        ( !core_run || fifo_empty ),
    .i_fifo_full         ( core_run && fifo_full ),
    .i_mem_busy          ( mem_busy ),
    .i_mem_done          ( mem_done ),
    .i_status_we         ( 1'b1 ),
    .i_pe_accum_overflow ( pe_accum_overflow ),
    .i_fifo_overflow     ( fifo_overflow ),
    .i_fifo_underflow    ( fifo_underflow ),
    .i_mem_addr_error    ( mem_addr_error ),
    .i_mem_access_error  ( mem_access_error ),
    .i_config_error      ( config_error ),
    .i_scale_overflow    ( scale_overflow ),
    .i_flag_we           ( flag_we ),
    .i_clip_counter      ( clip_counter_next ),
    .i_clip_counter_we   ( !core_run || clip_cnt_clr || clip_event ),
    .i_fifo_count        ( fifo_count ),
    .i_fifo_count_we     ( 1'b1 ),
    .i_mem_rdata         ( mem_rdata ),
    .i_mem_rdata_valid   ( mem_rdata_valid ),
    .i_fifo_rdata        ( fifo_rdata ),
    .i_fifo_rd_valid     ( core_run && fifo_rd_valid )
  );
endmodule
