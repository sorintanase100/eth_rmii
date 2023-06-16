`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 15.11.2021 16:17:08
// Design Name: 
// Module Name: ethernet_tb
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module ethernet_tb;
    
   // Clock definition
   parameter CLK_PERIOD = 10; // 100 Mhz (counter is in ns)
   parameter RST_COUNT = 10; //Clock cycles that reset is high
   
   reg clk = 0;
   reg rst;
   reg [4:0] BTN;
   
   always begin
      clk   = #(CLK_PERIOD) ~clk;
   end
   
   // reset definition
   initial begin
      rst = 1;
      #(RST_COUNT*CLK_PERIOD)@(posedge clk)
        rst = 0;
      #20000 BTN = 'b10000;
      #20000 BTN = 'b01000;
      #20000 BTN = 'b00010;
      #20000 BTN = 'b00100;
      #20000 BTN='b00001;
      #1000000 BTN = 'b00010;
   end


 ethernet_top ethernet_top_i(
    .CLK(clk),
    .RST_N(~rst),
    .BTN(BTN)
    );
    
endmodule
