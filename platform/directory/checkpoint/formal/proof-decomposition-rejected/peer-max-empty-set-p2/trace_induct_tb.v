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
  reg [1:0] PI_req_valid;
  wire [0:0] PI_clk = clock;
  reg [0:0] PI_rst;
  reg [1:0] PI_req_addr;
  reg [1:0] PI_req_data;
  reg [1:0] PI_req_write;
  mesi_directory UUT (
    .req_valid(PI_req_valid),
    .clk(PI_clk),
    .rst(PI_rst),
    .req_addr(PI_req_addr),
    .req_data(PI_req_data),
    .req_write(PI_req_write)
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
    // UUT.$auto$async2sync.\cc:101:execute$6623  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6629  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6635  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6641  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6647  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6659  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6671  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6677  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6695  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6725  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6737  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6749  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6761  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6767  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6785  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6791  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6797  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6803  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6809  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6815  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6833  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6839  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6845  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6851  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6857  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6863  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6875  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6881  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6887  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6893  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6899  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6905  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6911  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6965  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6971  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6977  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$6983  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7049  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7055  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7067  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7073  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7079  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7085  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7091  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7097  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7103  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7109  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7115  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7121  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7127  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7133  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7139  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7145  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7151  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7157  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7163  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7169  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7175  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7181  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7187  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7193  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7199  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7205  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7235  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7241  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7271  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7277  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7283  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7289  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7295  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7301  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7313  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7319  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$7325  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6633  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6639  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6645  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6651  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6657  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6669  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6675  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6681  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6687  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6693  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6705  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6711  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6729  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6735  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6741  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6747  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6759  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6765  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6771  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6777  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6783  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6789  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6795  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6801  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6807  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6813  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6819  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6825  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6831  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6837  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6843  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6849  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6855  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6861  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6867  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6873  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6885  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6891  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6897  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6903  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6909  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6915  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6921  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6927  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6933  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6939  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6945  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6957  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6963  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6969  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6975  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6981  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6987  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6993  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$6999  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7017  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7023  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7029  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7035  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7041  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7047  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7053  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7059  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7065  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7071  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7077  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7083  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7089  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7095  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7101  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7119  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7125  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7131  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7143  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7155  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7161  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7167  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7179  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7185  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7191  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7197  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7203  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7209  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7215  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7221  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7227  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7233  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7239  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7245  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7251  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7257  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7263  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7269  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7275  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7281  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7287  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7293  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7299  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7311  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7317  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7323  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$7335  = 1'b0;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_5914 = 1'b1;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_5915 = 1'b0;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_5916 = 1'b1;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_5917 = 3'b010;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_5919 = 3'b001;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_5920 = 1'b0;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_5921 = 1'b0;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_5922 = 2'b00;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_5924 = 3'b010;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_5926 = 2'b10;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_5927 = 1'b0;
    UUT._witness_.anyinit_flatten_g_core_0__l1__procdff_5861 = 1'b0;
    UUT._witness_.anyinit_flatten_g_core_0__l1__procdff_5862 = 1'b0;
    UUT._witness_.anyinit_flatten_g_core_1__l1__procdff_5861 = 1'b0;
    UUT._witness_.anyinit_flatten_g_core_1__l1__procdff_5862 = 1'b0;
    UUT._witness_.anyinit_procdff_5847 = 1'b0;
    UUT._witness_.anyinit_procdff_5850 = 1'b0;
    UUT._witness_.anyinit_procdff_5852 = 1'b0;
    UUT._witness_.anyinit_procdff_5854 = 1'b0;
    UUT.f_golden = 1'b1;
    UUT.\f_prog[0] .age = 16'b0000000000111000;
    UUT.\f_prog[1] .age = 16'b0000000000000010;
    UUT.\g_bank[0] .bank.closed = 1'b0;
    UUT.\g_bank[0] .bank.data = 1'b0;
    UUT.\g_bank[0] .bank.\f_ride[0] .owed = 1'b0;
    UUT.\g_bank[0] .bank.\f_ride[1] .owed = 1'b0;
    UUT.\g_bank[0] .bank.\f_rr[0] .bypass = 2'b01;
    UUT.\g_bank[0] .bank.\f_rr[1] .bypass = 2'b00;
    UUT.\g_bank[0] .bank.f_started = 1'b1;
    UUT.\g_bank[0] .bank.fsm = 3'b010;
    UUT.\g_bank[0] .bank.gr_data = 1'b1;
    UUT.\g_bank[0] .bank.gr_state = 3'b001;
    UUT.\g_bank[0] .bank.\info[0]  = 2'b11;
    UUT.\g_bank[0] .bank.\info[1]  = 2'b01;
    UUT.\g_bank[0] .bank.kind = 2'b00;
    UUT.\g_bank[0] .bank.left = 3'b000;
    UUT.\g_bank[0] .bank.line = 1'b0;
    UUT.\g_bank[0] .bank.\mem[0]  = 1'b1;
    UUT.\g_bank[0] .bank.\mem[1]  = 1'b0;
    UUT.\g_bank[0] .bank.owned = 2'b00;
    UUT.\g_bank[0] .bank.pend = 2'b10;
    UUT.\g_bank[0] .bank.pr_inv = 1'b0;
    UUT.\g_bank[0] .bank.riders = 2'b00;
    UUT.\g_bank[0] .bank.src = 1'b0;
    UUT.\g_bank[0] .bank.supplied_q = 1'b1;
    UUT.\g_bank[0] .bank.turn = 1'b0;
    UUT.\g_core[0] .l1.addr = 1'b0;
    UUT.\g_core[0] .l1.\cache[0]  = 1'b1;
    UUT.\g_core[0] .l1.core_turn = 1'b0;
    UUT.\g_core[0] .l1.fsm = 2'b10;
    UUT.\g_core[0] .l1.out_left = 2'b00;
    UUT.\g_core[0] .l1.out_line = 1'b0;
    UUT.\g_core[0] .l1.out_pending = 1'b0;
    UUT.\g_core[0] .l1.out_type = 2'b00;
    UUT.\g_core[0] .l1.resp_valid = 1'b1;
    UUT.\g_core[0] .l1.\state[0]  = 3'b000;
    UUT.\g_core[0] .l1.\tags[0]  = 1'b1;
    UUT.\g_core[0] .l1.value = 1'b0;
    UUT.\g_core[0] .l1.vb_data = 1'b0;
    UUT.\g_core[0] .l1.vb_line = 1'b1;
    UUT.\g_core[0] .l1.vb_valid = 1'b0;
    UUT.\g_core[0] .l1.wr = 1'b0;
    UUT.\g_core[1] .l1.addr = 1'b1;
    UUT.\g_core[1] .l1.\cache[0]  = 1'b1;
    UUT.\g_core[1] .l1.core_turn = 1'b1;
    UUT.\g_core[1] .l1.fsm = 2'b00;
    UUT.\g_core[1] .l1.out_left = 2'b00;
    UUT.\g_core[1] .l1.out_line = 1'b0;
    UUT.\g_core[1] .l1.out_pending = 1'b0;
    UUT.\g_core[1] .l1.out_type = 2'b01;
    UUT.\g_core[1] .l1.resp_valid = 1'b1;
    UUT.\g_core[1] .l1.\state[0]  = 3'b000;
    UUT.\g_core[1] .l1.\tags[0]  = 1'b1;
    UUT.\g_core[1] .l1.value = 1'b1;
    UUT.\g_core[1] .l1.vb_data = 1'b0;
    UUT.\g_core[1] .l1.vb_line = 1'b1;
    UUT.\g_core[1] .l1.vb_valid = 1'b0;
    UUT.\g_core[1] .l1.wr = 1'b0;
    UUT.f_watch = 1'b0;

    // state 0
    PI_req_valid = 2'b11;
    PI_rst = 1'b0;
    PI_req_addr = 2'b10;
    PI_req_data = 2'b00;
    PI_req_write = 2'b01;
  end
  always @(posedge clock) begin
    // state 1
    if (cycle == 0) begin
      PI_req_valid <= 2'b11;
      PI_rst <= 1'b0;
      PI_req_addr <= 2'b00;
      PI_req_data <= 2'b11;
      PI_req_write <= 2'b11;
    end

    // state 2
    if (cycle == 1) begin
      PI_req_valid <= 2'b00;
      PI_rst <= 1'b0;
      PI_req_addr <= 2'b00;
      PI_req_data <= 2'b00;
      PI_req_write <= 2'b00;
    end

    genclock <= cycle < 2;
    cycle <= cycle + 1;
  end
endmodule
