module endian_switch 
/* Schimbarea ordinii de transmisie a octetilor
 FPGA - little endian(LSByte first)=> PC - big endian(MSByte first) */
  #(
    parameter BYTE_SIZE=8,
    parameter INPUT_BYTES=4
   )
	(
    input [INPUT_BYTES*BYTE_SIZE-1:0] in,
    output [INPUT_BYTES*BYTE_SIZE-1:0] out
	);

    parameter NUM_BYTES=INPUT_BYTES;
    reg [BYTE_SIZE-1:0] aux;
    //reg [BYTE_SIZE-1:0] aux2;
    reg [INPUT_BYTES*BYTE_SIZE-1:0] aux3;
  
    
    generate
        integer i;
        //genvar j;
        always @(in) begin
            for (i = 1; i < NUM_BYTES+1; i=i+1) begin

                aux = in[(NUM_BYTES-i+1)*BYTE_SIZE-1 -: BYTE_SIZE];

                /*for(j=1; j<=BYTE_SIZE;j=j+1) begin
                    
                    aux2[BYTE_SIZE-j] = aux[j-1]; // Modifica ordinea bitilor dintr-un octet
                end*/
                aux3[i*BYTE_SIZE-1 -: BYTE_SIZE] = aux; // Ordoneaza octetii incepand cu MSByte.
            end
        end
    endgenerate
    assign out = aux3;
 
endmodule
