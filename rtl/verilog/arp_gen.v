module arp_gen
#(
	parameter [47:0] SOURCE_MAC = 48'h002b67324222, //48'h080027fbdd65,
	parameter [31:0] SOURCE_IP = 32'hac140a05,
	parameter [31:0] DEST_IP = 32'hac140a04,
	parameter WORD_BYTES = 1
)
(
	input clk,
	input rst,
	//input [WORD_BYTES*8-1:0] tdata,
	input arp_enable,
	input [47:0] SHA,
	input [31:0] SPA,
	
	output [WORD_BYTES*8-1:0] arp_data
	
);
//28 octeti - PDU

//ARP Cache - lookup table pentru asociativitatea dintre adrese fizice si cele logice ( MAC - IP )
// ARP Cache :
	//- input date_receptie
	//- output date_emisie


// In caz ca nu se gaseste perechea in ARP cache , se va trimite un mesaj de tip broadcast (DEST_MAC=48'hffffffffffff)

    parameter ARP_BYTES = 28;
    reg [ARP_BYTES*8-1:0] arp_frame = 'h040a14ac000000000000050a14ac224232672a000100040600800100;
    reg [WORD_BYTES*8-1:0] arp_data_reg;
    reg [5:0] count = 'h0;
    wire tready;
    assign tready = (count == ARP_BYTES-1) ? 1'b1 : 1'b0;
    always@(posedge clk) begin
        if(rst) begin
            arp_data_reg <='h0;
            arp_frame <= 'h040a14ac000000000000050a14ac224232672a000100040600800100; 
        end 
        else begin
            if(arp_enable && !tready) begin
                arp_data_reg <= arp_frame[WORD_BYTES*8-1:0];
                arp_frame <= arp_frame >> WORD_BYTES*8;
            end
            else begin
                arp_frame <= 'h040a14ac000000000000050a14ac224232672a000100040600800100;
                arp_data_reg <= 'h0;
            end
            count <= count + 1'b1;
            if (tready) begin
                count <= 'h0;
            end
        end
    end
    assign arp_data = arp_data_reg;
    
    
/*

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
	reg  [WORD_BYTES*8-1:0]				data_buffer;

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
	
	wire arp_enable2;
	//assign arp_enable2 = (rst) ? 1'b0 : arp_enable;

    // Masina de stari cu 3 procese
    // 1. Se decide in care stare se duce prima oara
    always@(*)
    begin
        case (current_state)
			IDLE   :
            begin
                if (arp_enable == 1'b1 ) begin
                    next_state = HTYPE;
                end
                else begin
                    next_state = current_state;
                end
            end
            HTYPE   :
            begin
                if (state_counter == HTYPE_BYTES-1 ) begin
                    next_state = PTYPE;

                end
                else begin
                    next_state = current_state;

                end
            end
            PTYPE:
            begin
                if (state_counter == PTYPE_BYTES-1) begin
                    next_state = HLEN;
                end
                else begin
                    next_state = current_state;

                end
            end
            HLEN:
            begin
                if (state_counter == HLEN_BYTES-1) begin
                    next_state = PLEN;
                end
                else begin
                    next_state = current_state;

                end
            end
			PLEN:
            begin
                if (state_counter == PLEN_BYTES-1) begin
                    next_state = OPER;
                end
                else begin
                    next_state = current_state;

                end
            end
            OPER  :
            begin
                if (state_counter == OPER_BYTES-1) begin
                    next_state = SHA; 
                end
                else begin
                    next_state = current_state;

                end
            end
            SHA  :
            begin
                if (state_counter == SHA_BYTES-1) begin
                    next_state = SPA;
                end
                else begin
                    next_state = current_state;

                end
            end
            SPA  :
            begin
                if (state_counter == SPA_BYTES-1) begin
                    next_state = THA;
                end
                else begin
                    next_state = current_state;

                end
            end
            THA   :
            begin
                if (state_counter == THA_BYTES-1) begin
                    next_state = TPA;
                end
                else begin
                    next_state = current_state;

                end
            end
			TPA :
            begin
                if (state_counter == TPA_BYTES-1) begin
                    next_state = WAIT;
                end
                else begin
                    next_state = current_state;
                end

            end
            WAIT :
            begin
                if (state_counter == WAIT_BYTES-1) begin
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
	
    reg [WORD_BYTES*8-1:0]    tx_data;


    //3. Decizii pentru variabilele de iesire in functie de fiecare stare
    always@(*) //la fiecare incrementare a counter_state.
    begin
        case (current_state)
            IDLE   :
            begin
                tx_data  = 'h0;

            end
            HTYPE  :
            begin
                tx_data  = htype_buffer[WORD_BYTES*8-1:0];
            end
            PTYPE  :
            begin
                tx_data  = ptype_buffer[WORD_BYTES*8-1:0];
            end
            HLEN  :
            begin
                tx_data  = hlen_buffer[WORD_BYTES*8-1:0];

            end
            PLEN :
            begin
                tx_data  = plen_buffer[WORD_BYTES*8-1:0];

            end
            OPER  :
            begin
                tx_data  = oper_buffer[WORD_BYTES*8-1:0];
            end
            SHA:
            begin
                tx_data  = sha_buffer[WORD_BYTES*8-1:0];
            end
            SPA   :
            begin
                tx_data  = spa_buffer[WORD_BYTES*8-1:0];
            end
			THA   :
            begin
                tx_data  = tha_buffer[WORD_BYTES*8-1:0];
            end
			TPA   :
            begin
                tx_data  = tpa_buffer[WORD_BYTES*8-1:0];
            end
            WAIT  :
            begin
                tx_data  = 'h0;
            end
			
            default:
            begin
                tx_data = 'h0;
            end
        endcase
    end
	
	
	wire [47:0] mac_src;
	wire [31:0] ip_src;
	wire [31:0] ip_dest;
	
	endian_switch #( .BYTE_SIZE(8), .INPUT_BYTES(6) ) endian_switch_src_mac ( .in(SOURCE_MAC), .out(mac_src) );
	endian_switch #( .BYTE_SIZE(8), .INPUT_BYTES(4) ) endian_switch_src_ip ( .in(SOURCE_IP), .out(ip_src) );
	endian_switch #( .BYTE_SIZE(8), .INPUT_BYTES(4) ) endian_switch_dest_ip ( .in(DEST_IP), .out(ip_dest));

    //  Manipularea bufferelor in functie de stare
    always@(posedge clk) begin
        if (rst == 1) begin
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
                htype_buffer 		<= 'h0100;
				ptype_buffer 		<= 'h0080;
				hlen_buffer 		<= 'h06;
				plen_buffer 		<= 'h04;
				oper_buffer 		<= 'h0100; //REQUEST - 1 , REPLY - 2
				sha_buffer 			<= mac_src;
				spa_buffer 			<= ip_src;
				tha_buffer 			<= 'h0;
				tpa_buffer 			<= ip_dest;

            end

            // Descarcarea bufferului in functie de latimea simbolului
            if (current_state == HTYPE) begin
                htype_buffer <= htype_buffer >> 8*WORD_BYTES;
            end
            if (current_state == PTYPE) begin
                ptype_buffer <= ptype_buffer >> 8*WORD_BYTES;
            end
            if (current_state == HLEN) begin
                hlen_buffer <= hlen_buffer >> 8*WORD_BYTES;
            end
            if (current_state == PLEN) begin
                plen_buffer <= plen_buffer >> 8*WORD_BYTES;
            end
			if (current_state == OPER) begin
                oper_buffer <= oper_buffer >> 8*WORD_BYTES;
            end
			if (current_state == SHA) begin
                sha_buffer <= sha_buffer >> 8*WORD_BYTES;
            end
			if (current_state == SPA) begin
                spa_buffer <= spa_buffer >> 8*WORD_BYTES;
            end
			if (current_state == THA) begin
                tha_buffer <= tha_buffer >> 8*WORD_BYTES;
            end
			if (current_state == TPA) begin
                tpa_buffer <= tpa_buffer >> 8*WORD_BYTES;
            end
        end
    end
	
	assign arp_data = tx_data;
	
	reg  [ARP_BYTES*8-1:0]  arp_frame2;
	assign arp_frame = arp_frame2;
	
	always@(posedge clk) begin
	
		arp_frame_buffer[WORD_BYTES*8-1:0] = tx_data;
		
		if(current_state == TPA && state_counter == 'h3) begin
			arp_frame_buffer <= arp_frame_buffer ;
			arp_frame2 <= arp_frame_buffer;
		end
		else begin
			arp_frame_buffer <= arp_frame_buffer << 8*WORD_BYTES;
		end
	
	end
*/
endmodule
