`ifndef VERILATOR
module testbench;
  reg [4095:0] vcdfile;
  reg clock;
`else
module testbench(input clock, output reg genclock);
  initial genclock = 1;
`endif
  reg genclock = 1;
  reg [31:0] cycle = 0;
  reg [1:0] PI_req_addr;
  reg [1:0] PI_req_write;
  reg [0:0] PI_rst;
  reg [1:0] PI_req_valid;
  reg [1:0] PI_req_data;
  wire [0:0] PI_clk = clock;
  mesi_directory UUT (
    .req_addr(PI_req_addr),
    .req_write(PI_req_write),
    .rst(PI_rst),
    .req_valid(PI_req_valid),
    .req_data(PI_req_data),
    .clk(PI_clk)
  );
`ifndef VERILATOR
  initial begin
    if ($value$plusargs("vcd=%s", vcdfile)) begin
      $dumpfile(vcdfile);
      $dumpvars(0, testbench);
    end
    #5 clock = 0;
    while (genclock) begin
      #5 clock = 0;
      #5 clock = 1;
    end
  end
`endif
  initial begin
`ifndef VERILATOR
    #1;
`endif
    // UUT.$auto$async2sync.\cc:101:execute$6680  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6686  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6692  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6698  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6704  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6716  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6728  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6734  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6752  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6782  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6794  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6806  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6818  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6824  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6842  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6848  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6854  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6860  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6866  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6872  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6890  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6896  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6902  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6908  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6914  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6920  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6932  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6938  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6944  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6950  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6956  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6962  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6968  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7010  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7016  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7022  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7028  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7034  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7100  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7106  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7118  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7124  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7130  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7136  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7142  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7148  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7154  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7160  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7166  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7172  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7178  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7184  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7190  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7196  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7202  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7208  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7214  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7220  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7226  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7232  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7238  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7244  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7250  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7256  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7286  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7292  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7322  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7328  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7334  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7340  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7346  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7352  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7364  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7370  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7376  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6690  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6696  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6702  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6708  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6714  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6726  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6732  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6738  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6744  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6750  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6762  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6768  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6786  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6792  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6798  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6804  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6816  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6822  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6828  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6834  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6840  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6846  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6852  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6858  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6864  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6870  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6876  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6882  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6888  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6894  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6900  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6906  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6912  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6918  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6924  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6930  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6942  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6948  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6954  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6960  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6966  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6972  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6978  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6984  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6990  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6996  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7002  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7014  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7020  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7026  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7032  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7038  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7044  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7050  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7068  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7074  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7080  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7086  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7092  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7098  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7104  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7110  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7116  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7122  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7128  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7134  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7140  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7146  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7152  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7170  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7176  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7182  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7194  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7206  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7212  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7218  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7230  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7236  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7242  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7248  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7254  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7260  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7266  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7272  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7278  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7284  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7290  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7296  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7302  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7308  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7314  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7320  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7326  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7332  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7338  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7344  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7350  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7362  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7368  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7374  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7386  = 1'b0;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_5972 = 1'b1;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_5973 = 1'b0;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_5974 = 1'b1;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_5975 = 3'b000;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_5977 = 3'b100;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_5978 = 1'b0;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_5979 = 1'b0;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_5980 = 2'b00;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_5982 = 3'b100;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_5984 = 2'b00;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_5985 = 1'b0;
    UUT._witness_.anyinit_flatten_g_core_0__l1__procdff_5919 = 1'b0;
    UUT._witness_.anyinit_flatten_g_core_0__l1__procdff_5920 = 1'b0;
    UUT._witness_.anyinit_flatten_g_core_1__l1__procdff_5919 = 1'b0;
    UUT._witness_.anyinit_flatten_g_core_1__l1__procdff_5920 = 1'b0;
    UUT._witness_.anyinit_procdff_5902 = 1'b0;
    UUT._witness_.anyinit_procdff_5905 = 1'b0;
    UUT._witness_.anyinit_procdff_5907 = 1'b0;
    UUT._witness_.anyinit_procdff_5909 = 1'b0;
    UUT.f_golden = 1'b1;
    UUT.\f_probe_left[0]  = 16'b0000000000000001;
    UUT.\f_probe_prev[0]  = 3'b010;
    UUT.\f_prog[0] .age = 16'b1111111111111110;
    UUT.\f_prog[1] .age = 16'b0000000000000000;
    UUT.\g_bank[0] .bank.closed = 1'b0;
    UUT.\g_bank[0] .bank.data = 1'b1;
    UUT.\g_bank[0] .bank.\f_ride[0] .owed = 1'b0;
    UUT.\g_bank[0] .bank.\f_ride[1] .owed = 1'b0;
    UUT.\g_bank[0] .bank.\f_rr[0] .bypass = 2'b01;
    UUT.\g_bank[0] .bank.\f_rr[1] .bypass = 2'b00;
    UUT.\g_bank[0] .bank.f_started = 1'b1;
    UUT.\g_bank[0] .bank.fsm = 3'b010;
    UUT.\g_bank[0] .bank.gr_data = 1'b1;
    UUT.\g_bank[0] .bank.gr_state = 3'b001;
    UUT.\g_bank[0] .bank.\info[0]  = 2'b11;
    UUT.\g_bank[0] .bank.\info[1]  = 2'b00;
    UUT.\g_bank[0] .bank.kind = 2'b00;
    UUT.\g_bank[0] .bank.left = 3'b000;
    UUT.\g_bank[0] .bank.line = 1'b0;
    UUT.\g_bank[0] .bank.\mem[0]  = 1'b1;
    UUT.\g_bank[0] .bank.\mem[1]  = 1'b0;
    UUT.\g_bank[0] .bank.owned = 2'b00;
    UUT.\g_bank[0] .bank.pend = 2'b01;
    UUT.\g_bank[0] .bank.pr_inv = 1'b0;
    UUT.\g_bank[0] .bank.riders = 2'b11;
    UUT.\g_bank[0] .bank.src = 1'b1;
    UUT.\g_bank[0] .bank.supplied_q = 1'b0;
    UUT.\g_bank[0] .bank.turn = 1'b0;
    UUT.\g_core[0] .l1.addr = 1'b1;
    UUT.\g_core[0] .l1.\cache[0]  = 1'b1;
    UUT.\g_core[0] .l1.core_turn = 1'b1;
    UUT.\g_core[0] .l1.fsm = 2'b00;
    UUT.\g_core[0] .l1.out_left = 2'b00;
    UUT.\g_core[0] .l1.out_line = 1'b1;
    UUT.\g_core[0] .l1.out_pending = 1'b0;
    UUT.\g_core[0] .l1.out_type = 2'b00;
    UUT.\g_core[0] .l1.resp_valid = 1'b0;
    UUT.\g_core[0] .l1.\state[0]  = 3'b010;
    UUT.\g_core[0] .l1.\tags[0]  = 1'b0;
    UUT.\g_core[0] .l1.value = 1'b1;
    UUT.\g_core[0] .l1.vb_data = 1'b1;
    UUT.\g_core[0] .l1.vb_line = 1'b1;
    UUT.\g_core[0] .l1.vb_valid = 1'b0;
    UUT.\g_core[0] .l1.wr = 1'b1;
    UUT.\g_core[1] .l1.addr = 1'b0;
    UUT.\g_core[1] .l1.\cache[0]  = 1'b1;
    UUT.\g_core[1] .l1.core_turn = 1'b0;
    UUT.\g_core[1] .l1.fsm = 2'b10;
    UUT.\g_core[1] .l1.out_left = 2'b00;
    UUT.\g_core[1] .l1.out_line = 1'b0;
    UUT.\g_core[1] .l1.out_pending = 1'b0;
    UUT.\g_core[1] .l1.out_type = 2'b00;
    UUT.\g_core[1] .l1.resp_valid = 1'b0;
    UUT.\g_core[1] .l1.\state[0]  = 3'b000;
    UUT.\g_core[1] .l1.\tags[0]  = 1'b0;
    UUT.\g_core[1] .l1.value = 1'b1;
    UUT.\g_core[1] .l1.vb_data = 1'b0;
    UUT.\g_core[1] .l1.vb_line = 1'b1;
    UUT.\g_core[1] .l1.vb_valid = 1'b0;
    UUT.\g_core[1] .l1.wr = 1'b0;
    UUT.f_watch = 1'b0;

    // state 0
    PI_req_addr = 2'b10;
    PI_req_write = 2'b11;
    PI_rst = 1'b0;
    PI_req_valid = 2'b01;
    PI_req_data = 2'b01;
  end
  always @(posedge clock) begin
    // state 1
    if (cycle == 0) begin
      PI_req_addr <= 2'b01;
      PI_req_write <= 2'b11;
      PI_rst <= 1'b0;
      PI_req_valid <= 2'b01;
      PI_req_data <= 2'b00;
    end

    // state 2
    if (cycle == 1) begin
      PI_req_addr <= 2'b00;
      PI_req_write <= 2'b00;
      PI_rst <= 1'b0;
      PI_req_valid <= 2'b00;
      PI_req_data <= 2'b00;
    end

    genclock <= cycle < 2;
    cycle <= cycle + 1;
  end
endmodule
