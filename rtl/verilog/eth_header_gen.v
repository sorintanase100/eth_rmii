`timescale 1ns / 1ps

module eth_header_gen
  #(
    //parameter [47:0] DEST_MAC = 48'he86a64e7e829,
    parameter [47:0] SOURCE_MAC = 48'he86a64e7e830

    )
   (
    input [47:0] DEST_MAC,
    input [15:0] TYPE_LENGTH,
	output [111:0] output_header
    );
	
   
   wire [47:0] header_mac_destination;
   wire [47:0] header_mac_source;
   wire [15:0] header_type_length;
  
   // Endian switch parameters
   endian_switch #( .BYTE_SIZE(8), .INPUT_BYTES(6) ) endian_switch_src_mac ( .in(SOURCE_MAC), .out(header_mac_source) );
   endian_switch #( .BYTE_SIZE(8), .INPUT_BYTES(6) ) endian_switch_dest_mac ( .in(DEST_MAC), .out(header_mac_destination) );
   endian_switch #( .BYTE_SIZE(8), .INPUT_BYTES(2) ) endian_switch_ipv4_length ( .in(TYPE_LENGTH), .out(header_type_length));
   /*assign header_mac_destination = DEST_MAC;
   assign header_mac_source = SOURCE_MAC;
   assign header_type_length = TYPE_LENGTH;*/
   
   /*assign output_header = {header_mac_destination,header_mac_source,header_type_length};*/

   assign output_header = {header_type_length,header_mac_source,header_mac_destination};
endmodule
