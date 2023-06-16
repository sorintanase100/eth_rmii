<h1>Ethernet (MAC Layer) source code (in Verilog) for a FastEthernet communication using RMII(Reduced Media Independent Interface) interface. </h1>
<img src="https://github.com/sorintanase100/eth_rmii/edit/main/IEEE_802_3_Ethernet_Frame_Format.png" alt="ETH_RMII">
![Ethernet frame format](https://github.com/sorintanase100/eth_rmii/edit/main/IEEE_802_3_Ethernet_Frame_Format.png/468x300?text=Ethernet+Frame+Format)
<pre>
The code comprises 3 main parts :<br>
    - Main module (Top) <= Where the signals are mapped to constraints , the payload is generated and other modules are wrapped together.<br>
        Details : <br>
            There are 2 others additionals codes :<br>
                - Buttons (buttons.v) <= where signals are mapped to constraints and used to generate a number defined on each button (there are 5) and also , to generate a different type of payload.<br>
                - 7-Segment-display (Seg_7_Display) <= where signals are mapped to constraints using the counter for packets received without error.<br>
    -Tx module (packet_gen.v) <= where packets are generated usign a FSM (Full State Machine) for each field of Ethernet packet structure and passed through a buffer (FIFO).<br>
        Details : <br>
    -Rx module (packet_recv.v) <= where packets are received usign a FSM (Full State Machine) for each field of Ethernet packet structure and passed through a buffer (FIFO). <br>
        Details :

The code works only for Nexys DDR 4 ! 
</pre>

