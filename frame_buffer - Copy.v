// frame_buffer.v
// Stores one full 320x240 frame in Xilinx BRAM
// Write port: from camera_interface
// Read port: from img_preprocessor
// Raises frame_done when a complete frame has been written

module frame_buffer (
    input  wire        clk,
    input  wire        rst,
    // Write port (from camera_interface)
    input  wire [15:0] wr_data,       // RGB565 pixel
    input  wire        wr_valid,      // write enable pulse
    input  wire        frame_start,   // resets write address
    // Read port (from img_preprocessor)
    input  wire [16:0] rd_addr,       // 0..76799 (320*240-1)
    output reg  [15:0] rd_data,       // pixel at rd_addr
    // Status
    output reg         frame_done     // high when full frame written, cleared on next frame_start
);

    localparam FRAME_PIXELS = 17'd76800; // 320 * 240

    // Infer Xilinx BRAM: 76800 x 16-bit
    (* ram_style = "block" *)
    reg [15:0] bram [0:76799];

    // Write logic
    reg [16:0] wr_addr;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            wr_addr    <= 0;
            frame_done <= 0;
        end else begin
            if (frame_start) begin
                wr_addr    <= 0;
                frame_done <= 0;
            end else if (wr_valid && wr_addr < FRAME_PIXELS) begin
                bram[wr_addr] <= wr_data;
                wr_addr       <= wr_addr + 1;
                if (wr_addr == FRAME_PIXELS - 1)
                    frame_done <= 1;
            end
        end
    end

    // Read logic (synchronous — 1 cycle latency)
    always @(posedge clk) begin
        rd_data <= bram[rd_addr];
    end

endmodule
