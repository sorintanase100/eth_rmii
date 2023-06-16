<h1>Ethernet (MAC Layer) source code (in Verilog) for a FastEthernet communication using RMII(Reduced Media Independent Interface) interface. </h1>

Preamble|DestinationMACaddress|SourceMACaddress|Type/Length|UserData|FrameCheckSequence (FCS)
    8	           6	              6	            2	    46 - 1500	        4
The code comprises 3 main parts :
    - Main module (Top) <= Where the signals are mapped to constraints , the payload is generated and other modules are wrapped together.
        Details : 
            There are 2 others additionals codes :
                - Buttons (buttons.v) <= where signals are mapped to constraints and used to generate a number defined on each button (there are 5) and also , to generate a different type of payload.
                - 7-Segment-display (Seg_7_Display) <= where signals are mapped to constraints using the counter for packets received without error.
    -Tx module (packet_gen.v) <= where packets are generated usign a FSM (Full State Machine) for each field of Ethernet packet structure and passed through a buffer (FIFO).
        Details : 
    -Rx module (packet_recv.v) <= where packets are received usign a FSM (Full State Machine) for each field of Ethernet packet structure and passed through a buffer (FIFO). 
        Details :


