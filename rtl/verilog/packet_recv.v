`timescale 1ns / 1ps

module packet_recv
  #(
    parameter SYMBOL_WIDTH = 2,
    parameter WORD_BYTES = 4
    )
    
   (
    input clk,
    input rst,
    
    output [WORD_BYTES*8-1:0] s_axis_rdata,
    output  s_axis_rfirst,
    output  s_axis_rlast, 
    output  s_axis_rready, 
    output s_axis_rvalid,
	
	output [31:0] packets_counter,
	output [31:0] packets_err_counter,
	output [31:0] packets_valid_counter,
	
	output arp_en_tx,
	output [47:0] SHA_reply,
	output [31:0] SPA_reply,

    inout rx_dv,
	output rx_err,
    inout [SYMBOL_WIDTH-1:0] rxd
);
    
    
	/*assign s_axis_rfirst = (rxd == 2'b11) ? 1'b0 : 1'b1 ;*/
    /*parameter PACKET_PAYLOAD_BYTES = PACKET_PAYLOAD_WORDS*WORD_BYTES;*/
	
    reg [WORD_BYTES*8-1:0] s_axis_rdata2;
    assign s_axis_rdata = s_axis_rdata2;
	
    reg s_axis_rlast2;
    assign s_axis_rlast = s_axis_rlast2;
	
    reg s_axis_rfirst2;
    assign s_axis_rfirst = s_axis_rfirst2;
    
    assign s_axis_rvalid = (s_axis_rfirst == 0) ? 1'b1 : 1'b0;
    reg s_axis_rvalid2;
	reg s_axis_rvalid2_d;
    /*assign s_axis_rvalid = s_axis_rvalid2;*/
	
	
	  // State machine
    //{IDLE, PREAMBLE, SFD, HEADER, DATA, FCS, WAIT};
    parameter [2:0] IDLE=3'h0;
    /*parameter [2:0] PREAMBLE=3'h1;
    parameter [2:0] SFD=3'h2; */
    parameter [2:0] HEADER=3'h1;
   /* parameter [2:0] LLC=3'h4;*/
    parameter [2:0] DATA=3'h2;
    parameter [2:0] FCS=3'h3;
    parameter [2:0] WAIT=3'h4;


    reg [2:0] current_state = IDLE;
    reg [2:0] next_state = IDLE;
	
	reg [31:0] packets_counter2;
	reg [31:0] packets_err_counter2;
	reg [31:0] packets_valid_counter2;
	
	assign packets_counter = packets_counter2;
	assign packets_err_counter = packets_err_counter2;
	assign packets_valid_counter = packets_valid_counter2 ;
	
	
    always@(posedge clk)
    begin
        if(rst) begin
        
            s_axis_rfirst2 <= 1'b1; // Primul simbol util din cadru - pe negativ
            s_axis_rlast2  <= 1'b0; // Ultimul simbol util din cadru

        end
        else begin
            if (s_axis_rvalid && s_axis_rready) begin
                if (s_axis_rlast2) begin
                    // Dupa ultimul impuls , asigneaza tfirst
                    s_axis_rfirst2 <= 1;
					

                end
                else begin
                    s_axis_rfirst2 <= 0;

                end
            end
			else begin
			
			if (rxd == 2'b11 && current_state == IDLE) begin
					
					s_axis_rfirst2 <= 0;
						
			end
			
			end
        end
    end


    // Numarul de octeti transmisi in fiecare stare

    parameter HEADER_BYTES = 14;
    /*parameter LLC_BYTES = 3; */
    parameter FCS_BYTES = 4;
    /*parameter DATA_BYTES = 0; */ //  DATA_BYTES ?
    parameter WAIT_BYTES = 12;
    parameter SFD_BYTES = 1;
    parameter PREAMBLE_BYTES = 7;
	parameter LENGTH_TYPE_BYTES=2;
	parameter MAC_BYTES = 6;



    // Buffere pentru headere si stari
    
    /*reg  [HEADER_BYTES*8-1:0]   	    header;*/
    reg  [HEADER_BYTES*8-1:0]   	    header_buffer; //FCS added later
    /*reg  [LLC_BYTES*8-1:0]		 	    llc_buffer; */
    reg  [WORD_BYTES*8-1:0]     		data_buffer;
    wire  [FCS_BYTES*8-1:0]     		fcs; //FCS
    reg  [FCS_BYTES*8-1:0]      		fcs_buffer;
	wire  [FCS_BYTES*8-1:0]      		fcs_check_buffer;
	reg [LENGTH_TYPE_BYTES*8-1:0] 	type_length_field;

    //Freq : 25 MHz->50 MHz <=> MII - 4 bits => RMII - 2 bits

	//Ceil - log2
    function integer custom_clog2;
        input integer value;
        integer result;
        begin
            result = 0;
            value = value - 1;
            while (value > 0) begin
                value = value >> 1;
                result = result + 1;
            end
            custom_clog2 = result;
        end
    endfunction
    // Inverseaza ordinea
    function [15:0] reverse_bits;
        input [15:0] data;
        input integer size;
        integer i;
        reg [15:0] result;
        begin
            for (i = 0; i < size; i = i + 4) begin
                result[i+3-:3] = data[size - i - 1-:3]; 
            end

        reverse_bits = result;
        end
    endfunction
	
	
  
    // Numarul de iteratii pe perioada de simbol
    parameter HEADER_LENGTH = HEADER_BYTES*8/SYMBOL_WIDTH;
    /*parameter LLC_LENGTH = LLC_BYTES*8/MII_WIDTH;*/
    parameter WAIT_LENGTH = WAIT_BYTES*8/SYMBOL_WIDTH;
    parameter SFD_LENGTH = SFD_BYTES*8/SYMBOL_WIDTH;
    parameter PREAMBLE_LENGTH = PREAMBLE_BYTES*8/SYMBOL_WIDTH;
    parameter FCS_LENGTH = FCS_BYTES*8/SYMBOL_WIDTH;
    /*parameter DATA_LENGTH = DATA_BYTES*8/MII_WIDTH;*/
    parameter DATA_COUNTER_BITS = custom_clog2(WORD_BYTES*8/SYMBOL_WIDTH); // 
	parameter LENGTH_TYPE = LENGTH_TYPE_BYTES*8/SYMBOL_WIDTH;
    parameter MAC_LENGTH = MAC_BYTES*8/SYMBOL_WIDTH;


    parameter FIFO_DEPTH = 2048;
    // Data fifo
    wire         fifo_full;
    wire         fifo_empty;
    wire  [10:0]   fifo_count;
    wire [WORD_BYTES*8-1:0]  fifo_out;
    reg           fifo_rd_en;
    wire          fifo_wr_en;

    wire          packet_start_valid;
    reg           packet_valid;
    wire          fifo_has_space;

    assign fifo_has_space = (fifo_count < FIFO_DEPTH ) ? 1'b1 : 1'b0;
    // Acest lucru indica faptul ca acest pachet are spatiu pentru a intra în fifo

    assign packet_start_valid = (!s_axis_rvalid) && s_axis_rfirst && s_axis_rready && fifo_has_space;
    // Pachetul porneste atunci cand primul simbol al fluxului de date ?i fluxul este pregatit si cand este spatiu in fifo
    // În caz contrar, este omis
    
    reg fifo_wr_en2;
    // Creaza indicator de validare a pachetului
    always@(posedge clk)
    begin
        if(rst) begin
            packet_valid <= 1'b0;
            fifo_wr_en2 <= 1'b0;

        end
        else begin
            // Daca inceputului pachetului e valid
            if (!packet_start_valid) begin
                // Atunci intregul pachet e valid
                packet_valid <= 1'b1;

            end

            // Daca e capatul pachetului valid
            if (packet_valid && s_axis_rvalid && s_axis_rready && s_axis_rlast) begin
                // Atunci reprezinta sfarsitul pachetului
                packet_valid <= 1'b0;
            end
            if (s_axis_rvalid & s_axis_rready & (packet_start_valid || packet_valid)) begin
                fifo_wr_en2 <= 1'b1;
            end
            else begin
                fifo_wr_en2 <= 1'b1;
            end
            
        end
    end

    // Inregistreaza doar pachete valide
    assign fifo_wr_en = s_axis_rvalid & s_axis_rready & (packet_start_valid || packet_valid);
    //packet_start-valid - pentru primul cuvant din pachet
    //packet_valid - pentru restul cuvintelor din pachet
    // acestea pentru a nu a avea un buffer supraincarcat , astfel nu va fi o discontinuitate in mijlocul pachetului(lipsa biti in mijloc)
    
	// Pregatit cand este spatiu in buffer
    assign s_axis_rready = (fifo_has_space & s_axis_rfirst) | packet_valid;
    
    fifo_synchronous
    #(
    .WIDTH(8*WORD_BYTES),
    .DEPTH(FIFO_DEPTH)
    )
    fifo_synchronous_i
    (
        .clk(clk),
        .rst(rst),
        .buf_in(s_axis_rdata2),
        .wr_en(fifo_wr_en2),
        .rd_en(fifo_rd_en),
        .buf_out(fifo_out),
        .full(fifo_full),
        .empty(fifo_empty),
        .count(fifo_count)
    );
    

    // contorizeaza timpul  cat sta in fiecare stare
    reg [31:0] state_counter;
	reg type_length_indicator;
	reg mac_src_indicator;
	reg [MAC_BYTES*8-1:0] mac_src;
	wire [15:0] DATA_BYTES;
	wire [15:0] DATA_BYTES2;
	wire [15:0] DATA_LENGTH;
	
	//reg arp_en_rx;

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
                
                if ( s_axis_rfirst == 0 ) begin //Am nevoie de un indicator care sa ma faca sa intru in receptia datelor utile !
                    next_state = HEADER;
					s_axis_rvalid2_d <= 1'b1;
					s_axis_rvalid2 <= s_axis_rvalid2_d;
					//arp_en_rx <= 1'b0;
					

                end
                else begin
                    next_state = current_state;

                end
            end
            
            HEADER  :
            begin
                if (state_counter == HEADER_LENGTH-1) begin // 
                    next_state = DATA; //LLC
                    //arp_en_rx <= 1'b1;
										
                end
                else begin
                   // arp_en_rx <= 1'b0;
                    
					if ((state_counter >= (HEADER_LENGTH-LENGTH_TYPE-1)) && (state_counter < HEADER_LENGTH-1)) begin
						if(next_state == DATA) begin
							
							type_length_indicator <= 1'b0;
						end
						else begin
						
							type_length_indicator <= 1'b1;
						end
					end
					if ((state_counter >= (HEADER_LENGTH-MAC_LENGTH-LENGTH_TYPE-1)) && (state_counter < HEADER_LENGTH-LENGTH_TYPE-1)) begin
					   if(state_counter == (HEADER_LENGTH-LENGTH_TYPE-1)) begin
					   
					       mac_src_indicator <= 1'b0;
					   end
					
					
					else begin
					       mac_src_indicator <= 1'b1;
					end
					
					end
					
					next_state = current_state;
							
                end
				
				
            end
            /*LLC :
            begin
                if (state_counter == LLC_LENGTH-1) begin
                    next_state = DATA;
                end
                else begin
                    next_state = current_state;
                end

            end*/
            DATA  :
            begin
                if (state_counter == DATA_LENGTH-1) begin
                    next_state = FCS;
					s_axis_rlast2 <= 1'b1;
					//arp_en_rx <= 1'b0;
					
                   
                end
                else begin
                    next_state = current_state;
					s_axis_rlast2 <= 1'b0;
					//arp_en_rx <= 1'b1;

                end
            end
            FCS  :
            begin
                if (state_counter == FCS_LENGTH-1) begin
                    next_state = WAIT;
                    
                end
                else begin
                    //arp_en_rx <= 1'b0;
                    next_state = current_state;

                end
            end
            WAIT   :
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

	
    // Variabile dependente de stare
    reg [SYMBOL_WIDTH-1:0]    rx_data;
    reg                    rx_valid;
	reg 				   rx_error;
	
    reg                    fcs_en; // wire in loc de reg
    reg                    fcs_rst;
    
 
    //3. Decizii pentru variabilele de iesire in functie de fiecare stare
    always@(*) //la fiecare incrementare a counter_state.
    begin
        case (current_state)
            IDLE   :
            begin
                rx_valid = 1'b0;
                /*rx_data  = rxd;*/
                fcs_en   = 1'b0;
                fcs_rst  = 1'b1;
				type_length_indicator = 1'b0;
				mac_src_indicator = 1'b0;
				rx_error = 1'b0;

            end
            HEADER  :
            begin
                rx_valid = 1'b1;
                fcs_en   = 1'b1;
                fcs_rst  = 1'b0;
                if (type_length_indicator == 1'b1) begin
                    mac_src_indicator <= 1'b0;
					if (next_state == DATA) begin
						if (rx_data == 2'b00) begin
							type_length_field = type_length_field;
						end
						else begin
							type_length_field[LENGTH_TYPE_BYTES*8-1:LENGTH_TYPE_BYTES*8-SYMBOL_WIDTH] = rx_data;
						end
					end
					else begin
						
						type_length_field[LENGTH_TYPE_BYTES*8-1:LENGTH_TYPE_BYTES*8-SYMBOL_WIDTH] = rx_data;
					end
				end
				if (mac_src_indicator == 1'b1) begin
					
						mac_src[MAC_BYTES*8-1:MAC_BYTES*8-SYMBOL_WIDTH] = rx_data;
				end
				
            end
            DATA  :
            begin
               
				//type_length_indicator = 1'b0;
                rx_valid = 1'b1;
                fcs_en   = 1'b1;
                fcs_rst  = 1'b0;

            end
            FCS:
            begin
                
                rx_valid = 1'b1;
                fcs_en   = 1'b0;
                fcs_rst  = 1'b0;

            end
            WAIT   :
            begin
                
                rx_valid = 1'b0;
               /* rx_data  = 2'b00; */
                fcs_en   = 1'b0;
                fcs_rst  = 1'b0;

            end
            default:
            begin
                
                rx_valid = 1'b0;
                /*rx_data  = 2'b00;*/
                fcs_en   = 1'b0;
                fcs_rst  = 1'b0;

            end
        endcase
    end

    wire [DATA_COUNTER_BITS-1:0] data_ones;
    assign data_ones = {DATA_COUNTER_BITS{1'b1}};
    
	

    //  Manipularea bufferelor in functie de stare
    always@(posedge clk) begin
        if (rst == 1) begin
            header_buffer   		<= 'b0;
            fifo_rd_en      		<= 'b0;
            /*llc_buffer 				<= 'b0;*/
            data_buffer             <= 'b0;
			type_length_field 		<= 'b0;
			s_axis_rdata2			<= 'b0;
			mac_src                 <= 'b0;
			packets_counter2        <= 'b0;
			packets_err_counter2    <= 'b0;
			packets_valid_counter2  <= 'b0;
        end
        else begin
            fifo_rd_en      <= 0;

            // Cand e valabil fcs-ului , se incarca in buffer
            /*if (next_state == FCS && current_state != FCS) begin
                fcs_check_buffer <= fcs;
            end*/
            // Cand se transmit date , se incarca in buffer prin bufferul de la transmisie(fifo)
            if (next_state == DATA && current_state != DATA) begin
                s_axis_rdata2 <= data_buffer ;
                fifo_rd_en   <= 1'b1;

            end

            // Descarcarea bufferului in functie de latimea simbolului
            /*if (current_state == LLC) begin
                llc_buffer <= llc_buffer >> MII_WIDTH;
            end*/
            if (current_state == HEADER) begin
                header_buffer[HEADER_BYTES*8-1:HEADER_BYTES*8-SYMBOL_WIDTH] = rx_data ;
                header_buffer <= header_buffer >> SYMBOL_WIDTH;
				
				if(mac_src_indicator) begin
				    mac_src <= mac_src >> SYMBOL_WIDTH;
				end
			
				if (next_state == DATA) begin
					
						header_buffer <= header_buffer;
						type_length_indicator <= 1'b0;
				end
				else begin
					
					if (type_length_indicator == 1'b1) begin
				    
						type_length_field <= type_length_field >> SYMBOL_WIDTH ;
					end
					else begin
					       //arp_en_rx <= 1'b1;
					end
				
				end
                
					
				/*	
						DATA_BYTES = reverse_bits(type_length_field,16);
					else begin
						header_buffer <= header_buffer >> MII_WIDTH;
					end
				end
				
				else begin
					
					
				
				end		*/
            end
            if (current_state == DATA && next_state == DATA ) begin
                if (state_counter[DATA_COUNTER_BITS-1:0] == data_ones) begin //  se transmite in functie de latimea simbolului de la intrare
                    s_axis_rdata2 <= data_buffer ;
                    fifo_rd_en  <= 1'b1;

                end
                else begin
                    data_buffer[WORD_BYTES*8-1:WORD_BYTES*8-SYMBOL_WIDTH] = rx_data ;
                    data_buffer <= data_buffer >> SYMBOL_WIDTH;
					
                end
            end
			if ( current_state == DATA && next_state == FCS) begin
					s_axis_rlast2 <= 1'b1;
			end
			else begin
					s_axis_rlast2 <= 1'b0;
			end
            if (current_state == FCS) begin
                fcs_buffer[FCS_BYTES*8-1:FCS_BYTES*8-SYMBOL_WIDTH]  = rx_data ;
                if(next_state == WAIT ) begin
                    fcs_buffer <= fcs_buffer ;
                end
                else begin
                    fcs_buffer <= fcs_buffer >> SYMBOL_WIDTH; 
                end
				
            end
            if (current_state == WAIT ) begin
            
                if (next_state == WAIT) begin
					if (fcs_buffer!== fcs_check_buffer) begin
							rx_error <= 1'b1;
					end
					else begin
							rx_error <= 1'b0;
					end
					if ( rx_error == 1'b1 ) begin
							packets_err_counter2 <= packets_err_counter2 + 1'b1;
					end
					else begin
							packets_valid_counter2 <= packets_valid_counter2 + 1'b1;
					
					end
					packets_counter2 <= packets_counter2 + 1'b1;
				end
				else begin
				    fcs_buffer <= 'b0;
				end
				
           
            end
           
        end
    end
	
    
    endian_switch #( .BYTE_SIZE(8), .INPUT_BYTES(2) ) endian_switch_length ( .in(type_length_field), .out(DATA_BYTES2) );
	
    assign DATA_BYTES = (type_length_field == 'h0608) ? 28 : DATA_BYTES2;
    wire arp_en_rx;
    assign arp_en_rx = (DATA_BYTES == 28 && current_state == DATA) ? 1'b1: 1'b0;
    /*wire arp_en_rx;
    assign arp_en_rx = (DATA_BYTES == 28 && current_state == DATA) ? 1'b1 : 1'b0;
    */
    wire [MAC_BYTES*8-1:0] MAC_SRC ;
    endian_switch #( .BYTE_SIZE(8), .INPUT_BYTES(MAC_BYTES) ) endian_switch_mac ( .in(mac_src), .out(MAC_SRC) );

    arp_recv
    #
    (
     .SYMBOL_WIDTH(SYMBOL_WIDTH),
     .WORD_BYTES(WORD_BYTES)
    )
    arp_recv_i
    (
     .clk(clk),
     .rst(rst),
     .arp_en_rx(arp_en_rx),
     .MAC_SRC(MAC_SRC),
     .rx_data(rx_data),
     .arp_en_tx(arp_en_tx),
     .SHA_reply(SHA_reply),
     .SPA_reply(SPA_reply)
    );
    
    
	//assign DATA_BYTES = type_length_field << MII_WIDTH-1;
	assign DATA_LENGTH = DATA_BYTES *8/SYMBOL_WIDTH;
	
	assign fcs_check_buffer = (current_state == WAIT)? fcs : 'b0; 
    // CRC-32  : 0x4C11DB7
    crc_gen crc_gen_i
    (
     .clk(clk),
     .rst(rst || fcs_rst),
     .data_in(rx_data), /*rx_data , in loc de fcs_data*/
     .crc_en(fcs_en),
     .crc_out(fcs)
    );
	
	/*reg [1:0] fcs_data_in;*/

    reg rx_dv_i;

    assign rx_dv = rx_valid;

	assign rx_err = rx_error ;

    always@(posedge clk) begin

        if(rst) begin
            rx_dv_i <= 1'b0;
        end
        else begin
			
		  rx_data <= rxd ;
			
			
        end
    end

endmodule
