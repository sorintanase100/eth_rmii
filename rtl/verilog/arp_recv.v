`timescale 1ns / 1ps

module arp_recv
#
(
 parameter SYMBOL_WIDTH = 2,
 parameter WORD_BYTES = 1,
 parameter [31:0] SOURCE_IP = 'hc0a80002  //192.168.0.2 ~ C0A80002
 )
(
    input clk,
    input rst,
    input arp_en_rx,
    input [47:0] MAC_SRC,
    input [SYMBOL_WIDTH-1:0] rx_data,
    
    output arp_en_tx,
    output [47:0] SHA_reply,
    output [31:0] SPA_reply
 );
    
   
 // Number of bytes transferred in each stage
 
	parameter ARP_BYTES = 28;
    parameter HTYPE_BYTES = 2;
    parameter PTYPE_BYTES = 2;
    parameter HLEN_BYTES = 1;
	parameter PLEN_BYTES = 1;
	parameter OPER_BYTES = 2;
	parameter SHA_BYTES = 6;
	parameter SPA_BYTES = 4;
	parameter THA_BYTES = 6;
	parameter TPA_BYTES = 4;
	parameter WAIT_BYTES = 16; // 4 FCS + 12 WAIT BYTES
	
	 // Numarul de iteratii pe perioada de simbol
    parameter HTYPE_LENGTH = HTYPE_BYTES*8/SYMBOL_WIDTH;
    parameter PTYPE_LENGTH = PTYPE_BYTES*8/SYMBOL_WIDTH;
    parameter HLEN_LENGTH = HLEN_BYTES*8/SYMBOL_WIDTH;
    parameter PLEN_LENGTH = PLEN_BYTES*8/SYMBOL_WIDTH;
    parameter OPER_LENGTH = OPER_BYTES*8/SYMBOL_WIDTH;
    parameter SHA_LENGTH = SHA_BYTES*8/SYMBOL_WIDTH;
    parameter SPA_LENGTH = SPA_BYTES*8/SYMBOL_WIDTH;
    parameter THA_LENGTH = THA_BYTES*8/SYMBOL_WIDTH;
    parameter TPA_LENGTH = TPA_BYTES*8/SYMBOL_WIDTH;
    parameter WAIT_LENGTH = WAIT_BYTES*8/SYMBOL_WIDTH;
    

	
	
	// header and state buffers
    wire [ARP_BYTES*8-1:0]           	arp_frame;
    reg  [ARP_BYTES*8-1:0]   	    	arp_frame_buffer;
	reg  [HTYPE_BYTES*8-1:0]			htype_buffer;
	reg  [PTYPE_BYTES*8-1:0]			ptype_buffer;
	reg  [HLEN_BYTES*8-1:0]				hlen_buffer;
	reg  [PLEN_BYTES*8-1:0]				plen_buffer;
	reg  [OPER_BYTES*8-1:0]				oper_buffer;
	reg  [SHA_BYTES*8-1:0]				sha_buffer;
    reg  [SPA_BYTES*8-1:0]     			spa_buffer;
    reg  [THA_BYTES*8-1:0]	        	tha_buffer; 
    reg  [TPA_BYTES*8-1:0]     			tpa_buffer; 
	reg  [SYMBOL_WIDTH-1:0]				data_buffer;

  // State machine
    //{IDLE,HTYPE, PTYPE, HLEN, PLEN, OPER, SHA, SPA, THA, TPA};
	parameter [3:0] IDLE  = 4'h0;
    parameter [3:0] HTYPE = 4'h1;
    parameter [3:0] PTYPE = 4'h2;
    parameter [3:0] HLEN  = 4'h3;
    parameter [3:0] PLEN  = 4'h4;
  
    parameter [3:0] OPER  = 4'h5;
	
    parameter [3:0] SHA   = 4'h6;
    parameter [3:0] SPA   = 4'h7;
	parameter [3:0] THA   = 4'h8;
	parameter [3:0] TPA   = 4'h9;
	parameter [3:0] WAIT  = 4'ha;


    reg [3:0] current_state = IDLE;
    reg [3:0] next_state = IDLE;
	
	
	 // contorizeaza timpul  cat sta in fiecare stare
    reg [31:0] state_counter;

    always@(posedge clk)
    begin
        if(rst) begin
            state_counter  <= 'd0;

        end
        else begin
            if (current_state != next_state) begin
                state_counter  <= 'd0;

            end
            else begin
                // in caz ca ramane in stare , incrementeaza
                state_counter <= state_counter  + 1'd1;
            end
        end
    end
	

    // Masina de stari cu 3 procese
    // 1. Se decide in care stare se duce prima oara
    always@(*)
    begin
        case (current_state)
			IDLE   :
            begin
                if (arp_en_rx == 1'b1 ) begin
                    next_state = HTYPE;
                end
                else begin
                    next_state = current_state;
                end
            end
            HTYPE   :
            begin
                if (state_counter == HTYPE_LENGTH-1 ) begin
                    next_state = PTYPE;

                end
                else begin
                    next_state = current_state;

                end
            end
            PTYPE:
            begin
                if (state_counter == PTYPE_LENGTH-1) begin
                    next_state = HLEN;
                end
                else begin
                    next_state = current_state;

                end
            end
            HLEN:
            begin
                if (state_counter == HLEN_LENGTH-1) begin
                    next_state = PLEN;
                end
                else begin
                    next_state = current_state;

                end
            end
			PLEN:
            begin
                if (state_counter == PLEN_LENGTH-1) begin
                    next_state = OPER;
                end
                else begin
                    next_state = current_state;

                end
            end
            OPER  :
            begin
                if (state_counter == OPER_LENGTH-1) begin
                    next_state = SHA; 
                end
                else begin
                    next_state = current_state;

                end
            end
            SHA  :
            begin
                if (state_counter == SHA_LENGTH-1) begin
                    next_state = SPA;
                end
                else begin
                    next_state = current_state;

                end
            end
            SPA  :
            begin
                if (state_counter == SPA_LENGTH-1) begin
                    next_state = THA;
                end
                else begin
                    next_state = current_state;

                end
            end
            THA   :
            begin
                if (state_counter == THA_LENGTH-1) begin
                    next_state = TPA;
                end
                else begin
                    next_state = current_state;

                end
            end
			TPA  :
            begin
                if (state_counter == TPA_LENGTH-1) begin
                    next_state = WAIT;
                end
                else begin
                    next_state = current_state;
                end

            end
            WAIT :
            begin
                if (state_counter == WAIT_LENGTH-1) begin
                    next_state = IDLE;
                end
                else begin
                    next_state = current_state;
                end

            end
            default:
            next_state = current_state;
        endcase
    end

    //2. Se inregistreaza in acea stare
    always@(posedge clk)
    begin
        if(rst) begin
            current_state <= IDLE;
        end
        else begin
            current_state <= next_state;
        end

    end
	
    reg [WORD_BYTES*8-1:0]    rx_data2;
    reg [SYMBOL_WIDTH-1:0]    rx_data_reg;


   
	reg tha_i;
	reg sha_i;
	reg spa_i;
	reg tpa_i;
	reg oper_i;
	
	wire [THA_BYTES*8-1:0] tha;
	wire [TPA_BYTES*8-1:0] tpa;
	wire [SHA_BYTES*8-1:0] sha;
	wire [SPA_BYTES*8-1:0] spa;
	
	
	endian_switch #( .BYTE_SIZE(8), .INPUT_BYTES(THA_BYTES) ) endian_switch_tha ( .in(tha_buffer), .out(tha) );
	endian_switch #( .BYTE_SIZE(8), .INPUT_BYTES(TPA_BYTES) ) endian_switch_tpa ( .in(tpa_buffer), .out(tpa) );
	endian_switch #( .BYTE_SIZE(8), .INPUT_BYTES(SHA_BYTES) ) endian_switch_sha ( .in(sha_buffer), .out(sha) );
	endian_switch #( .BYTE_SIZE(8), .INPUT_BYTES(SPA_BYTES) ) endian_switch_spa ( .in(spa_buffer), .out(spa) );
	
	wire [47:0] mac_src;
	wire [31:0] ip_src;
	wire [31:0] ip_dest;
	wire [47:0] mac_dest;
	// MAC Source - THA
	endian_switch #( .BYTE_SIZE(8), .INPUT_BYTES(6) ) endian_switch_src_mac ( .in(MAC_SRC), .out(mac_src) );
	// IP Source - TPA
	reg [31:0] ip_src2;
	//assign ip_src2 = (current_state == TPA && next_state == WAIT) ? tpa_buffer : 'b0;
	endian_switch #( .BYTE_SIZE(8), .INPUT_BYTES(4) ) endian_switch_ip_src ( .in(ip_src2), .out(ip_src));
	// MAC Dest - SHA
	reg [47:0] mac_dest2;
	//assign mac_dest2 = (current_state == SHA && next_state == SPA ) ? sha_buffer : 'b0;
	endian_switch #( .BYTE_SIZE(8), .INPUT_BYTES(6) ) endian_switch_mac_dest ( .in(mac_dest2), .out(mac_dest));
	// IP Dest - SPA
	reg [31:0] ip_dest2;
	//assign ip_dest2 = (current_state == SPA && next_state == THA ) ? spa_buffer : 'b0;
	endian_switch #( .BYTE_SIZE(8), .INPUT_BYTES(4) ) endian_switch_ip_dest ( .in(ip_dest2), .out(ip_dest));
	
	
	reg arp_en_tx2;

    //  Manipularea bufferelor in functie de stare
    always@(posedge clk) begin
        if (rst == 1 || !arp_en_rx) begin
            arp_frame_buffer  	<= 'b0;
            htype_buffer 		<= 'b0;
            ptype_buffer 		<= 'b0;
			hlen_buffer 		<= 'b0;
			plen_buffer 		<= 'b0;
			oper_buffer 		<= 'b0;
			sha_buffer 			<= 'b0;
			spa_buffer 			<= 'b0;
			tha_buffer 			<= 'b0;
			tpa_buffer 			<= 'b0;
            data_buffer         <= 'b0;
        end
        else begin

            // Incarcarea bufferelor
            if (current_state == IDLE) begin
				rx_data_reg <= 'b0;									//indicatori pentru detectia unor campuri - SRC_MAC + IP_TARGET
				sha_i <= 1'b0;
				spa_i <= 1'b0;
				tha_i <= 1'b0;
				tpa_i <= 1'b0;
				oper_i <= 1'b0;
            end
            arp_frame_buffer[ARP_BYTES*8-1:ARP_BYTES*8-SYMBOL_WIDTH] = rx_data;

            // Descarcarea bufferului in functie de latimea simbolului
            if (current_state == HTYPE && next_state != PTYPE) begin
            
                htype_buffer[HTYPE_BYTES*8-1:HTYPE_BYTES*8-SYMBOL_WIDTH] = rx_data;
                htype_buffer <= htype_buffer >> SYMBOL_WIDTH;
            end
            if (current_state == PTYPE && next_state != HLEN) begin
                ptype_buffer[PTYPE_BYTES*8-1:PTYPE_BYTES*8-SYMBOL_WIDTH] = rx_data;
                ptype_buffer <= ptype_buffer >> SYMBOL_WIDTH;
            end
            if (current_state == HLEN && next_state != PLEN) begin
                hlen_buffer[HLEN_BYTES*8-1:HLEN_BYTES*8-SYMBOL_WIDTH] = rx_data;
                hlen_buffer <= hlen_buffer >> SYMBOL_WIDTH;
            end
            if (current_state == PLEN && next_state != OPER) begin
                plen_buffer[PLEN_BYTES*8-1:PLEN_BYTES*8-SYMBOL_WIDTH] = rx_data;
                plen_buffer <= plen_buffer >> SYMBOL_WIDTH;
                
            end
			if (current_state == OPER) begin
			    if(next_state != SHA) begin
                    oper_i <= 1'b1;
                    oper_buffer[OPER_BYTES*8-1:OPER_BYTES*8-SYMBOL_WIDTH] = rx_data;
                    oper_buffer <= oper_buffer >> SYMBOL_WIDTH;
                end
                else begin
                    oper_i <= 1'b0;
                end
                
            end
        
			if (current_state == SHA) begin
			    if (next_state != SPA) begin
                    sha_i <= 1'b1;
                    sha_buffer[SHA_BYTES*8-1:SHA_BYTES*8-SYMBOL_WIDTH] = rx_data;
                    sha_buffer <= sha_buffer >> SYMBOL_WIDTH;
                end
                else begin
                    sha_i <= 1'b0;
                    mac_dest2 <= sha_buffer;
                end
            end
 
			if (current_state == SPA) begin
			    if (next_state != THA) begin
                    spa_i <= 1'b1;
                    spa_buffer[SPA_BYTES*8-1:SPA_BYTES*8-SYMBOL_WIDTH] = rx_data;
                    spa_buffer <= spa_buffer >> SYMBOL_WIDTH;
                end
                else begin
                    spa_i <= 1'b0;
                    ip_dest2 <= spa_buffer;
                end
            end
           
			if (current_state == THA) begin
			    if (next_state != TPA) begin
			        tha_i <= 1'b1;
                    tha_buffer[THA_BYTES*8-1:THA_BYTES*8-SYMBOL_WIDTH] = rx_data;
                    tha_buffer <= tha_buffer >> SYMBOL_WIDTH;
                    
                end
                else begin
                    tha_i <= 1'b0;
                end
            end
    
			if (current_state == TPA) begin
			    if (next_state != WAIT ) begin
                    tpa_i <= 1'b1;
                    tpa_buffer[TPA_BYTES*8-1:TPA_BYTES*8-SYMBOL_WIDTH] = rx_data;
                    tpa_buffer <= tpa_buffer >> SYMBOL_WIDTH;
                end
                else begin
                    tpa_i <= 1'b0;
			        arp_frame_buffer <= arp_frame_buffer ;
			        ip_src2 <= tpa_buffer ;
			        if (ip_src == SOURCE_IP) begin
			             arp_en_tx2 <= 1'b1;
			        end
			    
                end
            end
           arp_frame_buffer <= arp_frame_buffer >> SYMBOL_WIDTH;
        end
    end
	
	//assign rx_data = (arp_en_rx) ? rx_data2 : rx_data_reg;
	
	wire  [ARP_BYTES*8-1:0]  arp_frame2;
	//assign arp_frame = arp_frame2;
	assign arp_frame2 = (current_state == TPA && next_state == WAIT) ? arp_frame_buffer : 'b0;
	endian_switch #( .BYTE_SIZE(8), .INPUT_BYTES(ARP_BYTES) ) endian_switch_arp ( .in(arp_frame2), .out(arp_frame));
	
	//if (rst || arp_en_rx) arp_en_tx <= 0 else 
	assign arp_en_tx = (rst||arp_en_rx) ? 1'b0 : (ip_src == SOURCE_IP ? 1'b1 : 1'b0);
	
	assign SHA_reply = mac_dest;
    assign SPA_reply = ip_dest;

 
endmodule
