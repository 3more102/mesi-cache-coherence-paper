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
  reg [1:0] PI_req_write;
  reg [0:0] PI_rst;
  reg [1:0] PI_req_valid;
  reg [1:0] PI_req_addr;
  wire [0:0] PI_clk = clock;
  reg [1:0] PI_req_data;
  mesi_directory UUT (
    .req_write(PI_req_write),
    .rst(PI_rst),
    .req_valid(PI_req_valid),
    .req_addr(PI_req_addr),
    .clk(PI_clk),
    .req_data(PI_req_data)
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
    // UUT.$auto$async2sync.\cc:101:execute$5129  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5135  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5141  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5147  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5153  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5165  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5177  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5183  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5201  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5231  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5243  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5255  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5267  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5273  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5291  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5297  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5303  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5309  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5315  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5321  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5339  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5345  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5351  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5357  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5363  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5369  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5381  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5387  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5393  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5399  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5405  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5411  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5417  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5459  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5465  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5471  = 1'b0;
    // UUT.$auto$async2sync.\cc:101:execute$5477  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5139  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5145  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5151  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5157  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5163  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5175  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5181  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5187  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5193  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5199  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5211  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5217  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5235  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5241  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5247  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5253  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5265  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5271  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5277  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5283  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5289  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5295  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5301  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5307  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5313  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5319  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5325  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5331  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5337  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5343  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5349  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5355  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5361  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5367  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5373  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5379  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5391  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5397  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5403  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5409  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5415  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5421  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5427  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5433  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5439  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5445  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5451  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5463  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5469  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5475  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5481  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5487  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5493  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5511  = 1'b0;
    // UUT.$auto$async2sync.\cc:110:execute$5517  = 1'b0;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_4593 = 1'b0;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_4594 = 1'b0;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_4595 = 1'b1;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_4596 = 3'b011;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_4598 = 3'b100;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_4599 = 1'b1;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_4600 = 1'b0;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_4601 = 2'b00;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_4603 = 3'b000;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_4605 = 2'b00;
    UUT._witness_.anyinit_flatten_g_bank_0__bank__procdff_4606 = 1'b0;
    UUT._witness_.anyinit_flatten_g_core_0__l1__procdff_4540 = 1'b0;
    UUT._witness_.anyinit_flatten_g_core_0__l1__procdff_4541 = 1'b0;
    UUT._witness_.anyinit_flatten_g_core_1__l1__procdff_4540 = 1'b0;
    UUT._witness_.anyinit_flatten_g_core_1__l1__procdff_4541 = 1'b0;
    UUT._witness_.anyinit_procdff_4531 = 1'b1;
    UUT._witness_.anyinit_procdff_4534 = 1'b0;
    UUT.\f_prog[0] .age = 16'b0000000000100000;
    UUT.\f_prog[1] .age = 16'b1111111111111101;
    UUT.\g_bank[0] .bank.closed = 1'b0;
    UUT.\g_bank[0] .bank.\f_ride[0] .owed = 1'b0;
    UUT.\g_bank[0] .bank.\f_ride[1] .owed = 1'b0;
    UUT.\g_bank[0] .bank.\f_rr[0] .bypass = 2'b01;
    UUT.\g_bank[0] .bank.\f_rr[1] .bypass = 2'b00;
    UUT.\g_bank[0] .bank.f_started = 1'b1;
    UUT.\g_bank[0] .bank.fsm = 3'b000;
    UUT.\g_bank[0] .bank.gr_state = 3'b010;
    UUT.\g_bank[0] .bank.\info[0]  = 2'b10;
    UUT.\g_bank[0] .bank.\info[1]  = 2'b01;
    UUT.\g_bank[0] .bank.kind = 2'b00;
    UUT.\g_bank[0] .bank.left = 3'b000;
    UUT.\g_bank[0] .bank.line = 1'b0;
    UUT.\g_bank[0] .bank.owned = 2'b01;
    UUT.\g_bank[0] .bank.pend = 2'b00;
    UUT.\g_bank[0] .bank.pr_inv = 1'b1;
    UUT.\g_bank[0] .bank.riders = 2'b11;
    UUT.\g_bank[0] .bank.src = 1'b1;
    UUT.\g_bank[0] .bank.turn = 1'b0;
    UUT.\g_core[0] .l1.addr = 1'b1;
    UUT.\g_core[0] .l1.core_turn = 1'b0;
    UUT.\g_core[0] .l1.fsm = 2'b01;
    UUT.\g_core[0] .l1.out_left = 2'b00;
    UUT.\g_core[0] .l1.out_line = 1'b1;
    UUT.\g_core[0] .l1.out_pending = 1'b0;
    UUT.\g_core[0] .l1.out_type = 2'b10;
    UUT.\g_core[0] .l1.resp_valid = 1'b0;
    UUT.\g_core[0] .l1.\state[0]  = 3'b000;
    UUT.\g_core[0] .l1.\tags[0]  = 1'b1;
    UUT.\g_core[0] .l1.vb_line = 1'b1;
    UUT.\g_core[0] .l1.vb_valid = 1'b1;
    UUT.\g_core[0] .l1.wr = 1'b1;
    UUT.\g_core[1] .l1.addr = 1'b0;
    UUT.\g_core[1] .l1.core_turn = 1'b0;
    UUT.\g_core[1] .l1.fsm = 2'b00;
    UUT.\g_core[1] .l1.out_left = 2'b00;
    UUT.\g_core[1] .l1.out_line = 1'b0;
    UUT.\g_core[1] .l1.out_pending = 1'b0;
    UUT.\g_core[1] .l1.out_type = 2'b00;
    UUT.\g_core[1] .l1.resp_valid = 1'b0;
    UUT.\g_core[1] .l1.\state[0]  = 3'b000;
    UUT.\g_core[1] .l1.\tags[0]  = 1'b0;
    UUT.\g_core[1] .l1.vb_line = 1'b1;
    UUT.\g_core[1] .l1.vb_valid = 1'b0;
    UUT.\g_core[1] .l1.wr = 1'b1;

    // state 0
    PI_req_write = 2'b00;
    PI_rst = 1'b0;
    PI_req_valid = 2'b10;
    PI_req_addr = 2'b10;
    PI_req_data = 2'b00;
  end
  always @(posedge clock) begin
    // state 1
    if (cycle == 0) begin
      PI_req_write <= 2'b01;
      PI_rst <= 1'b0;
      PI_req_valid <= 2'b00;
      PI_req_addr <= 2'b11;
      PI_req_data <= 2'b00;
    end

    // state 2
    if (cycle == 1) begin
      PI_req_write <= 2'b00;
      PI_rst <= 1'b0;
      PI_req_valid <= 2'b00;
      PI_req_addr <= 2'b00;
      PI_req_data <= 2'b00;
    end

    genclock <= cycle < 2;
    cycle <= cycle + 1;
  end
endmodule
