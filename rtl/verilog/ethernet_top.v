`timescale 1ns / 1ps

module ethernet_top(
    input CLK,
    input RST_N,
    output ETH_MDC,
    inout ETH_MDIO,
    output ETH_RSTN,
    inout ETH_CRSDV,
    input ETH_RXERR,
    inout [1:0] ETH_RXD,
    output ETH_TXEN,
    output [1:0] ETH_TXD,
    output ETH_REFCLK,
    input ETH_INTN,
    input [4:0] BTN, // Pushbuttons
	
	output [6:0] SEG,
	output [7:0] AN,
	output DP
);


    wire rst; // poate fi si reg

    rst_gen rst_gen_i(
        .clk_in(CLK),
        .rst_in(~RST_N),
        .rst_out(rst)
    );

    wire eth_clk;
    wire eth_rst;
	wire eth_crsdv;
	wire [1:0] eth_rxd;

    // Boot Mode config
    // Mode 111
    assign ETH_CRSDV  = (eth_rst) ? 1'b1 : eth_crsdv;
    assign ETH_RXD[0] = (eth_rst) ? 1'b1 : 1'bz;
    assign ETH_RXD[1] = (eth_rst) ? 1'b1 : 1'bz;
   
   assign eth_rxd = ETH_RXD;
	
	/*reg [1:0] eth_rxd2;
	reg eth_crsdv2;
	
	assign ETH_CRSDV = eth_crsdv2;
	assign ETH_RXD = eth_rxd2;
	
	always@(posedge eth_clk) begin
	
		if(eth_rst == 1'b1) begin
			eth_rxd2 = 2'b11;
			eth_crsdv2 = 1'b1;
		end
		else begin
			eth_rxd2 <= eth_rxd;
			eth_crsdv2 <= eth_crsdv;
		end
	end*/
	
	

    // No mdio interface
    assign ETH_MDC = 0;

    eth_rst_gen eth_rst_gen_i(
        .clk(CLK),
        .rst(rst),
        .eth_clk_out(eth_clk),
        .eth_rst_out(eth_rst),
        .ETH_REFCLK(ETH_REFCLK),
        .ETH_RSTN(ETH_RSTN)
    );

    // Cronometru pentru a genera periodic pachete
    reg  packet_enable;
    reg [63:0] packet_timer;

    // Daca se simuleaza , sa se trimita pachete mai rar
`ifdef XILINX_SIMULATOR
   parameter packet_max = 1_000; //2000 ceasuri => 2000*10 ns => 20 ms
`else
    parameter packet_max = 100_000; // 1 s
`endif

   // parameter PACKET_PAYLOAD_BYTES = 'h0806; //Nr de octeti din payload
    parameter WORD_BYTES=1; // Nr de octeti dintr-un cuvant 
    parameter ARP_BYTES = 46;
	parameter ICMP_BYTES = 46;
	parameter UDP_BYTES = 46;
	
	wire [47:0] DEST_MAC;
	
	reg [ARP_BYTES*8-1:0] arp_frame = 'h0000000000000000000000000000000000000101A8C0224232672B000201A8C00100000000000100040600080100; //little endian
    reg [ICMP_BYTES*8-1:0] icmp_frame ='h00000000000000000000000000000000000001000002FFF70008FF01A8C00201A8C07DB60140004000002E000045; //little endian  
    reg [UDP_BYTES*8-1:0] udp_frame  ='h000000000000000000000000000000000000667C1A00000000000101A8C00201A8C06BB71140004000002E000045;; //little endian
                   
				   
	wire arp_enable;
	wire icmp_enable;
	wire udp_enable;
	wire length_64_enable;
	wire length_256_enable;
	
	wire [15:0] DATA_BYTES;
	wire [15:0] Ethertype;
	
	
	buttons buttons_i
	(
	.clk(eth_clk),
	.rst(eth_rst),
	.BTN(BTN),
	.enable(packet_enable),
	.arp_enable(arp_enable),
	.icmp_enable(icmp_enable),
	.udp_enable(udp_enable),
	.length_64_enable(length_64_enable),
	.length_256_enable(length_256_enable),
	.length(DATA_BYTES),
	.Ethertype(Ethertype)
	);
	
	/*assign DATA_BYTES = (PACKET_PAYLOAD_BYTES == 'h0806 && arp_enable) ? 28 :
	                    (PACKET_PAYLOAD_BYTES == 'h0800 && icmp_enable) ? 60 :
	                    (PACKET_PAYLOAD_BYTES == 'h0800 && udp_enable) ? 128 :
	                     PACKET_PAYLOAD_BYTES;*/
	                                         
	
	// !! De generat pachetele respective !! 
	/* CODUL DE ARP , ARP_CACHE , ICMP , UDP + inca un cod pentru switch si valorile pentru arp_enable si restul */
	

    reg  [WORD_BYTES*8-1:0] packet_data;

    wire [WORD_BYTES*8-1:0] s_axis_tdata;
    wire       s_axis_tvalid;
    wire       s_axis_tready;
    wire       s_axis_tlast;
	
	parameter SYMBOL_WIDTH = 2;
	/*
	arp_gen arp_gen_i
	(
	.clk(eth_clk),
	.rst(eth_rst),
	.arp_enable(arp_enable),
	.arp_data(arp_data),
	.SHA(),
	.SPA()
	);
	*/
	
	/* La fel si la ICMP ++ */
	
    reg packet_change;
    reg [15:0] DATA_BYTES2;
    reg [15:0] Ethertype2;
    // Se incrementeaza cronometrul ,iar cand atinge valoarea impusa , genereaza alt pachet
    always@(posedge eth_clk) begin
        if (eth_rst) begin
            packet_timer <= 'b0;
            packet_enable <= 1'b0;
            packet_data <= 'b0;
        end
        else if (s_axis_tready) begin
            packet_enable <= 'b0;

            if (packet_timer == packet_max) begin // cand se genereaza payloadul , se realizeaza transmisia.
                packet_timer <= 'b0;
                packet_enable <= 1'b1;
                arp_frame = 'h0000000000000000000000000000000000000101A8C0224232672B000201A8C00100000000000100040600080100; //little endian
                icmp_frame ='h00000000000000000000000000000000000001000002FFF70008FF01A8C00201A8C07DB60140004000002E000045; //little endian  
                udp_frame  ='h000000000000000000000000000000000000667C1A00000000000101A8C00201A8C06BB71140004000002E000045; //little endian

                       
            end
            else begin
                packet_timer <= packet_timer + 1'b1; // pe fiecare ceas se incrementeaza ( timpul de generare a unui payload)
            
            end
            if (s_axis_tvalid && s_axis_tready) begin
               
                
				if(arp_enable2 && DATA_BYTES2 == 46) begin
					packet_data <= arp_frame[WORD_BYTES*8-1:0];
					arp_frame   <= arp_frame >> 8*WORD_BYTES;
				end
				else if (icmp_enable2 && DATA_BYTES2 == 46) begin
					packet_data <= icmp_frame[WORD_BYTES*8-1:0];
					icmp_frame  <= icmp_frame >> 8*WORD_BYTES;
				end
				else if (udp_enable2 && DATA_BYTES2 == 46) begin
					packet_data <= udp_frame[WORD_BYTES*8-1:0];
					udp_frame  <= udp_frame >> 8*WORD_BYTES;
				end
				else begin
					packet_data <= packet_data + 1'b1; // valoarea datelor
					/*packet_data = $random;*/
					
				end
            end
        end
    end
    reg arp_enable2;
    reg icmp_enable2;
    reg udp_enable2;
    always@(posedge eth_clk) begin
        if(eth_rst) begin
            DATA_BYTES2 <= 128; //128 - default
            Ethertype2 <= DATA_BYTES;
            arp_enable2 <= 1'b0;
            icmp_enable2 <= 1'b0;
            udp_enable2 <= 1'b0;
        end
        else begin
            if(packet_enable) begin
                DATA_BYTES2 <= DATA_BYTES;
                Ethertype2 <= Ethertype;
                arp_enable2 <= arp_enable;
                icmp_enable2 <= icmp_enable;
                udp_enable2 <= udp_enable;
                
            end
        end
    end
    
    assign s_axis_tlast = packet_timer == DATA_BYTES2-1; //  ! ultimul simbol din payload
    assign s_axis_tvalid = packet_timer < DATA_BYTES2 ? 1'b1 : 1'b0; //transmisie valida cat timp se genereaza payload-ul
   
	
    assign s_axis_tdata = packet_data;
                           
    wire s_axis_rfirst;
    wire s_axis_rlast;
    wire [WORD_BYTES*8-1:0] s_axis_rdata ;
    wire s_axis_rvalid;
    wire s_axis_rready;
  
    wire arp_en_tx;
    wire [47:0] SHA_reply;
	wire [31:0] SPA_reply;
    
    assign DEST_MAC = (arp_enable) ? (arp_en_tx ? SHA_reply : 48'hffffffffffff) : 48'h002b67324222;
    
    packet_gen
    #(
    .SOURCE_MAC(48'h000000000001),
    .WORD_BYTES(WORD_BYTES),
	.MII_WIDTH(SYMBOL_WIDTH)
    )
    packet_gen_i
    (
        .clk(eth_clk),
        .rst(eth_rst),
        .DEST_MAC(DEST_MAC),
		.PACKET_PAYLOAD_LENGTH(DATA_BYTES2),
		.Ethertype(Ethertype2),
		.arp_enable(arp_enable||arp_en_tx),
		.icmp_enable(icmp_enable),
		.udp_enable(udp_enable),
        .s_axis_tdata(s_axis_tdata),
        .s_axis_tvalid(s_axis_tvalid),
        .s_axis_tlast(s_axis_tlast),
        .s_axis_tready(s_axis_tready),
        .tx_en(ETH_TXEN),
        .txd(ETH_TXD)
    );
	
	
	// RECEPTIE
	 
	wire [31:0] packets_counter;
	wire [31:0] packets_err_counter;
	wire [31:0] packets_valid_counter;
	
	
	 packet_recv
     #(
     .WORD_BYTES(WORD_BYTES),
	 .SYMBOL_WIDTH(SYMBOL_WIDTH)
	 )
	 packet_recv_i
     (
        .clk(eth_clk),
        .rst(eth_rst),
        .s_axis_rdata(s_axis_rdata),  //rdata - 8 biti
        .s_axis_rfirst(s_axis_rfirst),
        .s_axis_rvalid(s_axis_rvalid),
        .s_axis_rlast(s_axis_rlast),
        .s_axis_rready(s_axis_rready),
		.packets_counter(packets_counter),
		.packets_err_counter(packets_err_counter),
		.packets_valid_counter(packets_valid_counter),
		.arp_en_tx(arp_en_tx),
		.SHA_reply(SHA_reply),
		.SPA_reply(SPA_reply),
		.rx_dv(eth_crsdv),
        .rx_err(ETH_RXERR),
        .rxd(eth_rxd)
      );
      
 
	
	// Afisor 7 segmente
	
	
	seg7display seg7display_i
	(
		.x(packets_counter),
		.clk(eth_clk),
		.seg(SEG),
		.an(AN),
		.dp(DP)
	);

endmodule
