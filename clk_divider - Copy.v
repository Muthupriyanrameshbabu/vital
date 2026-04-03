// clk_divider.v
// Divides 100MHz Basys3 clock to 24MHz for OV7670 XCLK
// and generates baud tick for UART (115200)

module clk_divider (
    input  wire clk_100mhz,
    input  wire rst,
    output reg  clk_24mhz,    // OV7670 XCLK
    output reg  baud_tick      // 115200 baud enable pulse
);

    // --- 24 MHz generation ---
    // 100MHz / 24MHz ≈ 4.167 → alternate 4 and 5 cycle counts (fractional divider)
    reg [2:0] clk_cnt;
    reg       phase;

    always @(posedge clk_100mhz or posedge rst) begin
        if (rst) begin
            clk_cnt   <= 0;
            clk_24mhz <= 0;
            phase     <= 0;
        end else begin
            if ((!phase && clk_cnt == 3'd3) || (phase && clk_cnt == 3'd4)) begin
                clk_24mhz <= ~clk_24mhz;
                clk_cnt   <= 0;
                phase     <= ~phase;
            end else begin
                clk_cnt <= clk_cnt + 1;
            end
        end
    end

    // --- 115200 baud tick ---
    // 100MHz / 115200 ≈ 868 cycles per bit
    reg [9:0] baud_cnt;

    always @(posedge clk_100mhz or posedge rst) begin
        if (rst) begin
            baud_cnt  <= 0;
            baud_tick <= 0;
        end else if (baud_cnt == 10'd867) begin
            baud_cnt  <= 0;
            baud_tick <= 1;
        end else begin
            baud_cnt  <= baud_cnt + 1;
            baud_tick <= 0;
        end
    end

endmodule
