// camera_interface.v
// Captures RGB565 pixels from OV7670 on every PCLK edge
// Outputs one 16-bit pixel word with a 1-cycle valid strobe
// Resolution: 320x240 (QVGA)

module camera_interface (
    input  wire        clk,          // 100MHz system clock
    input  wire        rst,
    // OV7670 pins
    input  wire        cam_pclk,     // pixel clock from camera (~12MHz)
    input  wire        cam_href,     // high during active pixel row
    input  wire        cam_vsync,    // high at start of new frame
    input  wire [7:0]  cam_data,     // 8-bit pixel data bus (D[7:0])
    // Pixel output
    output reg  [15:0] pixel_data,   // RGB565 assembled word
    output reg         pixel_valid,  // 1-cycle pulse when pixel_data is ready
    output reg         frame_start   // 1-cycle pulse at start of each frame
);

    // --- Edge detection on PCLK (synchronize into 100MHz domain) ---
    reg pclk_d0, pclk_d1, pclk_d2;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pclk_d0 <= 0; pclk_d1 <= 0; pclk_d2 <= 0;
        end else begin
            pclk_d0 <= cam_pclk;
            pclk_d1 <= pclk_d0;
            pclk_d2 <= pclk_d1;
        end
    end
    wire pclk_rise = (pclk_d1 && !pclk_d2);

    // --- VSYNC edge detection ---
    reg vsync_d0, vsync_d1;
    always @(posedge clk or posedge rst) begin
        if (rst) begin vsync_d0 <= 0; vsync_d1 <= 0; end
        else begin vsync_d0 <= cam_vsync; vsync_d1 <= vsync_d0; end
    end
    wire vsync_rise = (vsync_d0 && !vsync_d1);

    // --- Pixel assembly ---
    // OV7670 sends 2 bytes per pixel on successive PCLK edges
    // First byte:  D[7:0] = pixel[15:8]  (high byte)
    // Second byte: D[7:0] = pixel[7:0]   (low byte)
    reg        byte_sel;   // 0 = first byte, 1 = second byte
    reg [7:0]  high_byte;

    // Synchronize href and data into 100MHz domain
    reg href_sync;
    reg [7:0] data_sync;
    always @(posedge clk) begin
        href_sync <= cam_href;
        data_sync <= cam_data;
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pixel_data  <= 0;
            pixel_valid <= 0;
            frame_start <= 0;
            byte_sel    <= 0;
            high_byte   <= 0;
        end else begin
            pixel_valid <= 0;
            frame_start <= 0;

            if (vsync_rise) begin
                frame_start <= 1;
                byte_sel    <= 0;
            end

            if (pclk_rise && href_sync) begin
                if (byte_sel == 0) begin
                    high_byte <= data_sync;
                    byte_sel  <= 1;
                end else begin
                    pixel_data  <= {high_byte, data_sync};
                    pixel_valid <= 1;
                    byte_sel    <= 0;
                end
            end

            // Reset byte counter on HREF going low (end of row)
            if (!href_sync) byte_sel <= 0;
        end
    end

endmodule
