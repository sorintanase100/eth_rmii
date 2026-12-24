`timescale 1ns / 1ps

module crc_gen
  (
   input [1:0]   	    data_in,
   input      		    crc_en,
   output [31:0]        crc_out,
   input        		rst,
   input         		clk
   );

   reg [31:0] lfsr_q;

   function [31:0] crc32_step;
      input [31:0] crc_in;
      input [1:0]  data;
      integer i;
      reg [31:0] temp;
      begin
         temp = crc_in;
         for (i = 0; i < 2; i = i + 1) begin
            if (temp[0] ^ data[i])
               temp = (temp >> 1) ^ 32'hEDB88320;
            else
               temp = temp >> 1;
         end
         crc32_step = temp;
      end
   endfunction

   assign crc_out = lfsr_q ^ 32'hffffffff;

  always @(posedge clk) begin
    if (rst)
      lfsr_q <= {32{1'b1}};
    else if (crc_en)
      lfsr_q <= crc32_step(lfsr_q, data_in);
  end
endmodule // crc
