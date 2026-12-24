module endian_switch 
/* Schimbarea ordinii de transmisie a octetilor
 FPGA - little endian(LSByte first)=> PC - big endian(MSByte first) */
  #(
    parameter BYTE_SIZE=8,
    parameter INPUT_BYTES=4
   )
	(
    input [INPUT_BYTES*BYTE_SIZE-1:0] in,
    output reg [INPUT_BYTES*BYTE_SIZE-1:0] out
	);

    parameter NUM_BYTES=INPUT_BYTES;
    integer i;

    always @(*) begin
        for (i = 0; i < NUM_BYTES; i=i+1) begin
            out[i*BYTE_SIZE +: BYTE_SIZE] =
                in[(NUM_BYTES-1-i)*BYTE_SIZE +: BYTE_SIZE];
        end
    end
 
endmodule
