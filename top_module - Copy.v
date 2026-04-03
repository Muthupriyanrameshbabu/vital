// top_module.v
// Top-level for plant disease detection FPGA design
// Board: Digilent Basys3 (Artix-7 XC7A35T)
// Camera: OV7670 (no FIFO version)
// Output: UART TX → PC Python backend

module top_module (
    input  wire        clk,          // 100MHz onboard clock (W5)
    input  wire        rst,          // btnC centre button (U18)
    // OV7670 camera (connect to Pmod JA)
    input  wire        cam_pclk,     // JA1
    input  wire        cam_href,     // JA2
    input  wire        cam_vsync,    // JA3
    input  wire [7:0]  cam_data,     // JA4..JB3 (8 pins)
    output wire        cam_xclk,     // JB4 — 24MHz clock to camera
    output wire        cam_sio_c,    // JB1 — SCCB SCL
    inout  wire        cam_sio_d,    // JB2 — SCCB SDA
    // UART to PC (Basys3 USB-UART bridge)
    output wire        uart_tx_pin   // mapped to UART TX in constraints
);

    // ----------------------------------------------------------------
    // Clock & baud generation
    // ----------------------------------------------------------------
    wire clk_24mhz, baud_tick;

    clk_divider u_clk (
        .clk_100mhz (clk),
        .rst        (rst),
        .clk_24mhz  (clk_24mhz),
        .baud_tick  (baud_tick)
    );

    assign cam_xclk = clk_24mhz;

    // ----------------------------------------------------------------
    // SCCB config — runs once at startup
    // ----------------------------------------------------------------
    wire config_done;

    sccb_master u_sccb (
        .clk         (clk),
        .rst         (rst),
        .sio_c       (cam_sio_c),
        .sio_d       (cam_sio_d),
        .config_done (config_done)
    );

    // ----------------------------------------------------------------
    // Camera pixel capture
    // ----------------------------------------------------------------
    wire [15:0] pixel_data;
    wire        pixel_valid;
    wire        frame_start;

    camera_interface u_cam (
        .clk         (clk),
        .rst         (rst | ~config_done),  // hold in reset until SCCB done
        .cam_pclk    (cam_pclk),
        .cam_href    (cam_href),
        .cam_vsync   (cam_vsync),
        .cam_data    (cam_data),
        .pixel_data  (pixel_data),
        .pixel_valid (pixel_valid),
        .frame_start (frame_start)
    );

    // ----------------------------------------------------------------
    // Frame buffer (BRAM)
    // ----------------------------------------------------------------
    wire [16:0] rd_addr;
    wire [15:0] rd_data;
    wire        frame_done;

    frame_buffer u_buf (
        .clk         (clk),
        .rst         (rst),
        .wr_data     (pixel_data),
        .wr_valid    (pixel_valid),
        .frame_start (frame_start),
        .rd_addr     (rd_addr),
        .rd_data     (rd_data),
        .frame_done  (frame_done)
    );

    // ----------------------------------------------------------------
    // Image preprocessor
    // ----------------------------------------------------------------
    wire [7:0]  preproc_byte;
    wire        preproc_valid;
    wire        preproc_done;
    wire        uart_ready;

    img_preprocessor u_pre (
        .clk             (clk),
        .rst             (rst),
        .frame_done      (frame_done),
        .uart_ready      (uart_ready),
        .rd_addr         (rd_addr),
        .rd_data         (rd_data),
        .pixel_out       (preproc_byte),
        .pixel_out_valid (preproc_valid),
        .preproc_done    (preproc_done)
    );

    // ----------------------------------------------------------------
    // UART TX
    // ----------------------------------------------------------------
    uart_tx u_uart (
        .clk       (clk),
        .rst       (rst),
        .baud_tick (baud_tick),
        .tx_data   (preproc_byte),
        .tx_valid  (preproc_valid),
        .tx_pin    (uart_tx_pin),
        .tx_ready  (uart_ready)
    );

endmodule
