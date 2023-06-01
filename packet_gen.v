`timescale 1ns / 1ps

module packet_gen
  #(
    parameter SOURCE_MAC = 48'he86a64e7e830,
    parameter MII_WIDTH = 2,
    
	/*parameter PACKET_PAYLOAD_WORDS = 64,*/
	parameter WORD_BYTES = 1
)
   (
    input clk,
    input rst,
	
	input [47:0] DEST_MAC,
	input [15:0] PACKET_PAYLOAD_LENGTH,
	input [15:0] Ethertype,

    input [WORD_BYTES*8-1:0] s_axis_tdata,
    input  s_axis_tvalid,
    input  s_axis_tlast,
    output s_axis_tready,
	
	input arp_enable,
	input icmp_enable,
	input udp_enable,

    output tx_en,
    output [MII_WIDTH-1:0] txd
);

    wire [15:0] PACKET_PAYLOAD_BYTES2 ;
	assign PACKET_PAYLOAD_BYTES2 = PACKET_PAYLOAD_LENGTH*WORD_BYTES;
    reg s_axis_tfirst;
    
    always@(posedge clk)
    begin
        if(rst) begin
            s_axis_tfirst <= 1'b1;

        end
        else begin
            if (s_axis_tvalid && s_axis_tready) begin
                if (s_axis_tlast) begin
                    // Dupa ultimul impuls , sa asignez tfirst
                    s_axis_tfirst <= 1'b1;

                end
                else begin
                    s_axis_tfirst <= 1'b0;

                end
            end
        end
    end


    // Numarul de octeti transmisi in fiecare stare

    parameter HEADER_BYTES = 14;
    /*parameter LLC_BYTES = 3;*/
    parameter FCS_BYTES = 4;
	
	wire [15:0] DATA_BYTES;
	assign DATA_BYTES = PACKET_PAYLOAD_LENGTH;
	//assign DATA_BYTES = (arp_enable) ? 16'd28 : (icmp_enable) ?  16'd60  : (udp_enable)  ?  16'd128 : Ethertype ;
	//assign DATA_BYTES = 28;							
	
	/*if (arp_enable == 1'b1) begin // ARP - 28 octeti - PDU
		parameter DATA_BYTES = 28; 
	end
	else if (icmp_enable == 1'b1) begin // ICMP - 20 octeti(header IP) + 8 octeti header(4 octeti fixi + 4 variabili) + (32 - 1472) octeti payload
		parameter DATA_BYTES = 60; //default 32 octeti payload
	end
	else if (udp_enable == 1'b1) begin // UDP - 20 octeti(header IP) + 8 octeti header + (8 - 65507) octeti payload
		parameter DATA_BYTES = 128; // 100 octeti payload
	end
	else begin
		parameter DATA_BYTES = PACKET_PAYLOAD_BYTES ;
	end*/
    
    parameter WAIT_BYTES = 12;
    parameter SFD_BYTES = 1;
    parameter PREAMBLE_BYTES = 7;



    // buffere pentru header si campuri
    wire [HEADER_BYTES*8-1:0]           header;
    reg  [HEADER_BYTES*8-1:0]   	    header_buffer; //FCS added later
    //reg  [LLC_BYTES*8-1:0]		 	    llc_buffer;
    reg  [WORD_BYTES*8-1:0]     		data_buffer;
    reg  [PREAMBLE_BYTES*8-1:0]	        preamble_buffer; //Preamble
    reg  [SFD_BYTES*8-1:0]     			sfd_buffer; // SFD
    wire  [FCS_BYTES*8-1:0]     		fcs; //FCS
    wire  [FCS_BYTES*8-1:0]      		fcs_buffer;


    //Freq : 25 MHz->50 MHz <=> MII - 4 bits => RMII - 2 bits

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
    // RMII interface is MII_WIDTH bits wide, so divide by MII_WIDTH to get the correct
    // Numarul de iteratii pe perioada de simbol
    parameter HEADER_LENGTH = HEADER_BYTES*8/MII_WIDTH;
    //parameter LLC_LENGTH = LLC_BYTES*8/MII_WIDTH;
    parameter WAIT_LENGTH = WAIT_BYTES*8/MII_WIDTH;
    parameter SFD_LENGTH = SFD_BYTES*8/MII_WIDTH;
    parameter PREAMBLE_LENGTH = PREAMBLE_BYTES*8/MII_WIDTH;
    parameter FCS_LENGTH = FCS_BYTES*8/MII_WIDTH;
	wire [31:0] DATA_LENGTH;
    assign DATA_LENGTH = DATA_BYTES << custom_clog2(8/MII_WIDTH);
    parameter DATA_COUNTER_BITS = custom_clog2(WORD_BYTES*8/MII_WIDTH);



    // State machine
    //{IDLE, PREAMBLE, SFD, HEADER, DATA, FCS, WAIT};
    parameter [2:0] IDLE=3'h0;
    parameter [2:0] PREAMBLE=3'h1;
    parameter [2:0] SFD=3'h2;
    parameter [2:0] HEADER=3'h3;
   // parameter [2:0] LLC=3'h4;
    parameter [2:0] DATA=3'h4;
    parameter [2:0] FCS=3'h5;
    parameter [2:0] WAIT=3'h6;


    reg [2:0] current_state = IDLE;
    reg [2:0] next_state = IDLE;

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

    assign fifo_has_space = (fifo_count < FIFO_DEPTH - DATA_BYTES ) ? 1'b1 : 1'b0; //PACKET_PAYLOAD_BYTES in loc de DATA_BYTES
    // Acest lucru indica faptul ca acest pachet are spa?iu pentru a intra în fifo

    assign packet_start_valid = s_axis_tvalid && s_axis_tready && s_axis_tfirst && fifo_has_space;
    // Pachetul porneste atunci cand primul simbol al fluxului de date ?i fluxul este pregatit si cand este spatiu in fifo
    // În caz contrar, este omis

    // Creaza indicator de validare a pachetului
    reg fifo_wr_en2;
    always@(posedge clk)
    begin
        if(rst) begin
            packet_valid <= 1'b0;
            fifo_wr_en2 <= 1'b0;

        end
        else begin
            // Daca inceputului pachetului e valid
            if (packet_start_valid) begin
                // Atunci intregul pachet e valid
                packet_valid <= 1'b1;

            end

            // Daca e capatul pachetului valid
            if (packet_valid && s_axis_tvalid && s_axis_tready && s_axis_tlast) begin
                // Atunci reprezinta sfarsitul pachetului
                packet_valid <= 1'b0;
            end
            if (s_axis_tvalid & s_axis_tready & (packet_start_valid || packet_valid)) begin
               fifo_wr_en2 <= 1'b1;   
            end
            else begin
                fifo_wr_en2 <= 1'b0;
            end
        end
    end

    // Doar pachete valide
    assign fifo_wr_en = (rst) ? 1'b0 : s_axis_tvalid & s_axis_tready & (packet_start_valid || packet_valid);
    //packet_start-valid - pentru primul cuvant din pachet
    //packet_valid - pentru restul cuvintelor din pachet
    // acestea pentru a nu a avea un buffer supraincarcat , astfel nu va fi o discontinuitate in mijlocul pachetului(lipsa biti in mijloc)
    // Pregatit cand este spatiu in buffer
    assign s_axis_tready = (fifo_has_space & s_axis_tfirst)  | packet_valid;

    // Genereaza headerul Ethernet
    eth_header_gen
    #(
    .SOURCE_MAC(SOURCE_MAC)
    )
    eth_header_gen_i
    (
    .DEST_MAC(DEST_MAC),
    .TYPE_LENGTH(Ethertype),
    .output_header(header)
    );

    fifo_synchronous
    #(
    .WIDTH(8*WORD_BYTES),
    .DEPTH(FIFO_DEPTH)
    )
    fifo_synchronous_i
    (
        .clk(clk),
        .rst(rst),
        .buf_in(s_axis_tdata),
        .wr_en(fifo_wr_en2),
        .rd_en(fifo_rd_en),
        .buf_out(fifo_out),
        .full(fifo_full),
        .empty(fifo_empty),
        .count(fifo_count)
    );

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
                //Daca sunt destule date in buffer,se va incepe transmisia
                if (fifo_count >= DATA_BYTES ) begin
                    next_state = PREAMBLE;

                end
                else begin
                    next_state = current_state;

                end
            end
            PREAMBLE:
            begin
                if (state_counter == PREAMBLE_LENGTH-1) begin
                    next_state = SFD;
                end
                else begin
                    next_state = current_state;

                end
            end
            SFD:
            begin
                if (state_counter == SFD_LENGTH-1) begin
                    next_state = HEADER;
                end
                else begin
                    next_state = current_state;

                end
            end
            HEADER  :
            begin
                if (state_counter == HEADER_LENGTH-1) begin
                    next_state = DATA; 
                end
                else begin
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
                end
                else begin
                    next_state = current_state;

                end
            end
            FCS  :
            begin
                if (state_counter == FCS_LENGTH-1) begin
                    next_state = WAIT;
                end
                else begin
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
    reg [MII_WIDTH-1:0]    tx_data;
    reg                    tx_valid;
    reg                    fcs_en; // wire in loc de reg
    reg                    fcs_rst;

    //3. Decizii pentru variabilele de iesire in functie de fiecare stare
    always@(*) //la fiecare incrementare a counter_state.
    begin
        case (current_state)
            IDLE   :
            begin
                tx_valid = 1'b0;
                tx_data  = 2'b00;
                fcs_en   = 1'b0;
                fcs_rst  = 1'b1;

            end
            PREAMBLE  :
            begin
                tx_valid = 1'b1;
                tx_data  = preamble_buffer[MII_WIDTH-1:0];
                fcs_en   = 1'b0;
                fcs_rst  = 1'b0;

            end
            SFD  :
            begin
                tx_valid = 1'b1;
                tx_data  = sfd_buffer[MII_WIDTH-1:0];
                fcs_en   = 1'b0;
                fcs_rst  = 1'b0;
            end
            HEADER  :
            begin
                tx_valid = 1'b1;
                tx_data  = header_buffer[MII_WIDTH-1:0];
                fcs_en   = 1'b1;
                fcs_rst  = 1'b0;

            end
            /*LLC :
            begin
                tx_valid = 1'b1;
                tx_data  = llc_buffer[MII_WIDTH-1:0];
                fcs_en   = 1'b1;
                fcs_rst  = 1'b0;

            end*/
            DATA  :
            begin
                tx_valid = 1'b1;
                tx_data  = data_buffer[MII_WIDTH-1:0];
                fcs_en   = 1'b1;
                fcs_rst  = 1'b0;

            end
            FCS:
            begin
                tx_valid = 1'b1;
                tx_data  = fcs_buffer[MII_WIDTH-1:0]; //fcs_buffer
                fcs_en   = 1'b0;
                fcs_rst  = 1'b0;

            end
            WAIT   :
            begin
                tx_valid = 1'b0;
                tx_data  = 2'b00;
                fcs_en   = 1'b0;
                fcs_rst  = 1'b0;

            end
            default:
            begin
                tx_valid = 1'b0;
                tx_data  = 2'b00;
                fcs_en   = 1'b0;
                fcs_rst  = 1'b0;

            end
        endcase
    end

    wire [DATA_COUNTER_BITS-1:0] data_ones;
    assign data_ones = {DATA_COUNTER_BITS{1'b1}};
    
   /* wire [FCS_BYTES*8-1:0] fcs_buffer2;
    wire [FCS_BYTES*8-1:0] fcs_buffer3;
    assign fcs_buffer2 = (current_state == FCS && state_counter == 'b0) ? {{(FCS_BYTES*8-MII_WIDTH){1'b0}},fcs[MII_WIDTH-1:0]} : 'b0;
    assign fcs_buffer3 = fcs_buffer2 << MII_WIDTH;
*/
    //  Manipularea bufferelor in functie de stare
    always@(posedge clk) begin
        if (rst == 1) begin
            header_buffer   		<= 'b0;
            preamble_buffer 		<= 'b0;
            fifo_rd_en      		<= 'b0;
            /*llc_buffer 				<= 'b0;*/
            data_buffer             <= 'b0;
            //fcs_buffer              <= 'b0;
        end
        else begin
            fifo_rd_en      <= 1'b0;

            // Incarcarea bufferelor
            if (current_state == IDLE) begin
                header_buffer   		<= header;
                /*llc_buffer			 	<= 24'h9f6f1d;*/
                preamble_buffer 		<= 56'h55555555555555;
                sfd_buffer     			<= 8'hd5;

            end
            // Cand e valabil fcs-ului , se incarca in buffer
            /*if (current_state == FCS) begin
                if(state_counter == 'b0) begin
                    fcs_buffer <= fcs ;
                end
                else begin
                    fcs_buffer <= fcs_buffer >> MII_WIDTH;
                end
            end*/
            
            /*if (current_state == FCS) begin
                fcs_buffer <= fcs_buffer >> MII_WIDTH;
            end*/
            // Cand se transmit date , se incarca in buffer prin bufferul de la transmisie(fifo)
            if (next_state == DATA && current_state != DATA) begin
                fifo_rd_en   <= 1'b1;
                data_buffer <= fifo_out;
                
            end

            // Descarcarea bufferului in functie de latimea simbolului
            /*if (current_state == LLC) begin
                llc_buffer <= llc_buffer >> MII_WIDTH;
            end*/
            if (current_state == HEADER) begin
                header_buffer <= header_buffer >> MII_WIDTH;
            end
            if (current_state == PREAMBLE) begin
                preamble_buffer <= preamble_buffer >> MII_WIDTH;
            end
            if (current_state == SFD) begin
                sfd_buffer <= sfd_buffer >> MII_WIDTH;
            end
            if (current_state == DATA && next_state == DATA) begin
                if (state_counter[DATA_COUNTER_BITS-1:0] == data_ones) begin //  se transmite in functie de latimea simbolului de la intrare
                    fifo_rd_en  <= 1'b1;
                    data_buffer <= fifo_out; //  
                    
                end
                else begin
                    data_buffer <= data_buffer >> MII_WIDTH;
                end
            end
            /*if (current_state == FCS) begin
                fcs_buffer <= fcs_buffer >> MII_WIDTH;
            end*/
        end
    end
 
    // CRC-32  : 0x4C11DB7
    
    assign fcs_buffer = (current_state == FCS)?((state_counter == 'b0)? fcs : fcs >> state_counter*MII_WIDTH): 'b0;  
    crc_gen crc_gen_i
    (
     .clk(clk),
     .rst(rst || fcs_rst),
     .data_in(tx_data),
     .crc_en(fcs_en),
     .crc_out(fcs)
    );

    reg tx_en_i;
    reg [MII_WIDTH-1:0] txd_i;

    assign tx_en = tx_en_i;
    assign txd = txd_i;

    always@(posedge clk) begin

        if(rst) begin
            tx_en_i = 1'b0;
        end
        else begin
            tx_en_i = tx_valid;
            txd_i   = tx_data;
        end
    end

endmodule
