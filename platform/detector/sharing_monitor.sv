// One completed reference per clock. A split requires serialized migration.
module sharing_monitor #(
 parameter integer LINES=4, WORDS=2, PORTS=2, THRESHOLD=3, GATE=1
)(
 input wire clk,rst,valid,store,ownership,
 input wire [$clog2(LINES)-1:0] line,
 input wire [$clog2(WORDS)-1:0] word_idx,
 input wire [$clog2(PORTS)-1:0] writer,
 input wire [7:0] victims,waited,traffic,
 output reg [LINES-1:0] split,
 output wire [WORDS-1:0] modified,
 output wire [$clog2(PORTS)-1:0] last_writer,
 output wire [1:0] confidence,
 output wire [7:0] accesses,transfers,invalidations,wait_sum,bus_ops
);
 reg [WORDS-1:0] mask[0:LINES-1];
 reg [$clog2(PORTS)-1:0] prev[0:LINES-1];
 reg [1:0] score[0:LINES-1];
 assign modified=mask[line];
 assign last_writer=prev[line];
 assign confidence=score[line];
 reg [7:0] accesses_q[0:LINES-1];
 assign accesses=accesses_q[line];
 reg [7:0] transfers_q[0:LINES-1];
 assign transfers=transfers_q[line];
 reg [7:0] invalidations_q[0:LINES-1];
 assign invalidations=invalidations_q[line];
 reg [7:0] wait_sum_q[0:LINES-1];
 assign wait_sum=wait_sum_q[line];
 reg [7:0] bus_ops_q[0:LINES-1];
 assign bus_ops=bus_ops_q[line];
 wire [WORDS-1:0] bit_sel=1'b1 << word_idx;
 wire change=|modified && writer!=last_writer;
 wire evidence=!(|(modified & bit_sel)) && waited>=GATE;
 function automatic [7:0] sat(input [7:0] a,b);
   reg [8:0] total;
   begin total=a+b; sat=total[8]?8'hff:total[7:0]; end
 endfunction
 integer i;
 always @(posedge clk) begin
   if(rst) begin
     split<=0;
     for(i=0;i<LINES;i=i+1) begin
       mask[i]<=0; prev[i]<=0; score[i]<=0;
       accesses_q[i]<=0;
       transfers_q[i]<=0;
       invalidations_q[i]<=0;
       wait_sum_q[i]<=0;
       bus_ops_q[i]<=0;
     end
   end else if(valid) begin
     accesses_q[line]<=sat(accesses,1);
     if(store && change && ownership) transfers_q[line]<=sat(transfers,1);
     invalidations_q[line]<=sat(invalidations,victims);
     wait_sum_q[line]<=sat(wait_sum,waited);
     bus_ops_q[line]<=sat(bus_ops,traffic);
     if(store) begin
       prev[line]<=writer;
       mask[line]<=change ? bit_sel : modified | bit_sel;
       if(change && ownership) begin
         if(evidence) begin
           if(confidence<3) score[line]<=confidence+1'b1;
           if(confidence>=THRESHOLD-1) split[line]<=1;
         end else if(confidence!=0) score[line]<=confidence-1'b1;
       end
     end
   end
 end
endmodule
