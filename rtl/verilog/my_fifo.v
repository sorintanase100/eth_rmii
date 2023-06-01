
/*===============================================================================================================================
   Design       : Single-clock Synchronous FIFO

   Description  : Fully synthesisable, configurable Single-clock Synchronous FIFO based on registers.
                  - Configurable Data width.
                  - Configurable Depth.
                  - Configurable Almost-full and Almost-empty signals.
                  - All status signals have zero cycle latency.
              
===============================================================================================================================*/

module fifo_synchronous #(
                   parameter WIDTH = 8      ,        // Data width
                   parameter DEPTH = 2048           // Depth of FIFO                   
                )

                (
                   input                   clk         ,        // Clock
                   input                   rst        ,        // Active-low Synchronous Reset
                   
                   input                   wr_en      ,        // Write Enable
                   input  [WIDTH- 1 : 0]   buf_in    ,        // Write-data
                   output                  full      ,        // Full signal

                   input                   rd_en      ,        // Read Enable
                   output [WIDTH - 1 : 0]  buf_out    ,        // Read-data
                 
                   output                  empty        ,      // Empty signal
				   output [$clog2(DEPTH) - 1 : 0] count
                );


/*-------------------------------------------------------------------------------------------------------------------------------
   Internal Registers/Signals
-------------------------------------------------------------------------------------------------------------------------------*/
reg [WIDTH - 1: 0] 				data_rg [DEPTH-1:0] ;        // Data array
reg [$clog2(DEPTH) - 1 : 0] wrptr_rg        ;        // Write pointer
reg [$clog2(DEPTH) - 1 : 0] rdptr_rg        ;        // Read pointer
reg [$clog2(DEPTH)     : 0] dcount_rg       ;        // Data counter
      
wire                        wr_en_s          ;        // Write Enable signal generated iff FIFO is not full
wire                        rd_en_s          ;        // Read Enable signal generated iff FIFO is not empty
wire                         full_s          ;        // Full signal
wire                         empty_s         ;        // Empty signal

integer i;

/*-------------------------------------------------------------------------------------------------------------------------------
   Synchronous logic to write to and read from FIFO
-------------------------------------------------------------------------------------------------------------------------------*/
always @ (posedge clk) begin

   if (rst) begin      
      
      for(i = 0; i < DEPTH ; i = i+1) begin
        data_rg[i]= 'b0;
      end
      wrptr_rg  <= 'b0              ;
      rdptr_rg  <= 'b0              ;      
      dcount_rg <= 'b0              ;

   end

   else begin   
            
      /* FIFO write logic */            
      if (wr_en_s) begin                          
                  
         data_rg [wrptr_rg] <= buf_in ;        // Data written to FIFO

         if (wrptr_rg == DEPTH - 1) begin
            wrptr_rg <= 0               ;        // Reset write pointer  
         end

         else begin
            wrptr_rg <= wrptr_rg + 1    ;        // Increment write pointer            
         end

      end

      /* FIFO read logic */
      if (rd_en_s) begin         

         if (rdptr_rg == DEPTH - 1) begin
            rdptr_rg <= 0               ;        // Reset read pointer
         end

         else begin
            rdptr_rg <= rdptr_rg + 1    ;        // Increment read pointer            
         end

      end

      /* FIFO data counter update logic */
      if (wr_en_s && !rd_en_s) begin               // Write operation
         dcount_rg <= dcount_rg + 1 ;
      end                    
      else if (!wr_en_s && rd_en_s) begin          // Read operation
         dcount_rg <= dcount_rg - 1 ;         
      end

   end

end


/*-------------------------------------------------------------------------------------------------------------------------------
   Continuous Assignments
-------------------------------------------------------------------------------------------------------------------------------*/

// Full and Empty internal
assign full_s      = (dcount_rg == DEPTH) ? 1'b1 : 1'b0                ; 
assign empty_s     = (dcount_rg == 0    ) ? 1'b1 : 1'b0                ;

// Write and Read Enables internal
assign wr_en_s      = wr_en & !full_s                               ;  
assign rd_en_s      = rd_en & !empty_s                              ;

// Full and Empty to output
assign full      = full_s                                          ;
assign empty     = empty_s                                        ;


// Read-data to output
assign buf_out   = data_rg [rdptr_rg]                             ;   

// Counter to output

assign count = dcount_rg ;
endmodule

/*=============================================================================================================================*/
