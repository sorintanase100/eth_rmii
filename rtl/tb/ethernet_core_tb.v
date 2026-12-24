`timescale 1ns/1ps

module ethernet_core_tb;
    reg clk = 1'b0;
    reg rst = 1'b1;
    reg [1:0] crc_data = 2'b00;
    reg crc_enable = 1'b0;
    wire [31:0] crc_value;

    wire [111:0] header_value;
    integer test_errors = 0;
    integer i;
    reg [7:0] byte_value;

    always #5 clk = ~clk;

    crc_gen crc_gen_i (
        .clk(clk),
        .rst(rst),
        .data_in(crc_data),
        .crc_en(crc_enable),
        .crc_out(crc_value)
    );

    eth_header_gen #(
        .SOURCE_MAC(48'h66778899aabb)
    ) header_i (
        .DEST_MAC(48'h001122334455),
        .TYPE_LENGTH(16'h0806),
        .output_header(header_value)
    );

    initial begin
        repeat (2) @(posedge clk);
        rst = 1'b0;

        if (header_value !== 112'h0608_bbaa99887766_554433221100) begin
            $display("FAIL: Ethernet header = %h", header_value);
            test_errors = test_errors + 1;
        end else begin
            $display("PASS: Ethernet header byte order");
        end

        #1;
        rst = 1'b1;
        @(posedge clk);
        #1;
        rst = 1'b0;
        crc_enable = 1'b1;

        for (i = 0; i < 9; i = i + 1) begin
            case (i)
                0: byte_value = 8'h31;
                1: byte_value = 8'h32;
                2: byte_value = 8'h33;
                3: byte_value = 8'h34;
                4: byte_value = 8'h35;
                5: byte_value = 8'h36;
                6: byte_value = 8'h37;
                7: byte_value = 8'h38;
                8: byte_value = 8'h39;
            endcase

            crc_data = byte_value[1:0];
            @(posedge clk); #1;
            crc_data = byte_value[3:2];
            @(posedge clk); #1;
            crc_data = byte_value[5:4];
            @(posedge clk); #1;
            crc_data = byte_value[7:6];
            @(posedge clk); #1;
        end

        crc_enable = 1'b0;
        #1;

        if (crc_value !== 32'hcbf43926) begin
            $display("FAIL: CRC-32 = %h, expected cbf43926", crc_value);
            test_errors = test_errors + 1;
        end else begin
            $display("PASS: CRC-32 check vector");
        end

        if (test_errors == 0)
            $display("PASS: RMII core self-check");
        else
            $display("FAIL: RMII core self-check (%0d failures)", test_errors);

        $finish;
    end
endmodule
