`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 05/20/2023 01:06:20 AM
// Design Name: 
// Module Name: buttons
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


module buttons(
    input clk,
    input rst,
    input [4:0] BTN, //BTN[0] - BTNC(64) ; BTN[1] - BTNU(256) ; BTN[2] - BTNL(UDP) ; BTN[3] - BTNR(ICMP) ; BTN[4] - BTND(ARP)
    
    input enable,
    
    output arp_enable,
    output icmp_enable,
    output udp_enable,
    output length_64_enable,
    output length_256_enable,
    
    output [15:0] length,
    output [15:0] Ethertype
    
 );
 
 reg arp_enable_reg;
 reg icmp_enable_reg;
 reg udp_enable_reg;
 reg length_64_enable_reg;
 reg length_256_enable_reg;
  
    always@(posedge clk) begin
        if(rst) begin
            length_64_enable_reg    <= 1'b0;
            arp_enable_reg          <= 1'b0;
            icmp_enable_reg         <= 1'b0;
            udp_enable_reg          <= 1'b0;
            length_256_enable_reg   <= 1'b0;
        end
        else begin
                if(BTN[0]) begin
                    length_64_enable_reg    <= 1'b1;
                    arp_enable_reg          <= 1'b0;
                    icmp_enable_reg         <= 1'b0;
                    udp_enable_reg          <= 1'b0;
                    length_256_enable_reg   <= 1'b0;
                end
                if(BTN[1]) begin
                    length_64_enable_reg    <= 1'b0;
                    arp_enable_reg          <= 1'b0;
                    icmp_enable_reg         <= 1'b0;
                    udp_enable_reg          <= 1'b0;
                    length_256_enable_reg   <= 1'b1;
                end
                if(BTN[2]) begin
                    length_64_enable_reg    <= 1'b0;
                    arp_enable_reg          <= 1'b0;
                    icmp_enable_reg         <= 1'b0;
                    udp_enable_reg          <= 1'b1;
                    length_256_enable_reg   <= 1'b0;
                end
                if(BTN[3]) begin
                    length_64_enable_reg    <= 1'b0;
                    arp_enable_reg          <= 1'b0;
                    icmp_enable_reg         <= 1'b1;
                    udp_enable_reg          <= 1'b0;
                    length_256_enable_reg   <= 1'b0;
                end
                if(BTN[4]) begin
                    length_64_enable_reg    <= 1'b0;
                    arp_enable_reg          <= 1'b1;
                    icmp_enable_reg         <= 1'b0;
                    udp_enable_reg          <= 1'b0;
                    length_256_enable_reg   <= 1'b0;
                end
        
        end
    end
    
    assign arp_enable = (enable) ? arp_enable_reg : 'b0;
    assign icmp_enable = (enable) ? icmp_enable_reg : 'b0;
    assign udp_enable = (enable) ? udp_enable_reg : 'b0;
    assign length_64_enable = (enable) ? length_64_enable_reg : 'b0;
    assign length_256_enable = (enable) ? length_256_enable_reg : 'b0;
    
    assign length = (arp_enable) ? 28 :
                    (icmp_enable)?  60:
                    (udp_enable) ?  128 :
                    (length_64_enable) ? 64 :
                    (length_256_enable)? 256 : 128;
                    
    assign Ethertype =   (arp_enable) ?  'h0806 :            
                         (icmp_enable)?  'h0800:            
                         (udp_enable) ?  'h0800:          
                         (length_64_enable)? 'h0040 :  
                         (length_256_enable)? 'h0100 : 'h0080  ;
   
                             
                    
endmodule
