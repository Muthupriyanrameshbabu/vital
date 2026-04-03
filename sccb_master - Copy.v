// sccb_master.v
// SCCB (I2C-like) master to configure OV7670 registers at startup
// Basys3: connect SDA → JA2, SCL → JA1 (open-drain with 4.7k pull-ups to 3.3V)

module sccb_master (
    input  wire clk,         // 100MHz system clock
    input  wire rst,
    output reg  sio_c,       // SCL
    inout  wire sio_d,       // SDA (bidirectional)
    output reg  config_done  // high when all regs written
);

    // OV7670 write address
    localparam OV7670_ADDR = 8'h42;

    // SCCB clock divider: 100MHz / 200kHz = 500 cycles
    localparam SCCB_DIV = 9'd499;

    reg [8:0]  sccb_cnt;
    reg        sccb_clk;

    // Clock divider for SCCB
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sccb_cnt <= 0; sccb_clk <= 0;
        end else if (sccb_cnt == SCCB_DIV) begin
            sccb_cnt <= 0; sccb_clk <= ~sccb_clk;
        end else begin
            sccb_cnt <= sccb_cnt + 1;
        end
    end

    // OV7670 register init table: {reg_addr, value}
    // Minimal set for 320x240 RGB565 output
    reg [15:0] init_rom [0:19];
    initial begin
        init_rom[0]  = 16'h1280; // COM7 reset
        init_rom[1]  = 16'h1204; // COM7: RGB, no QCIF
        init_rom[2]  = 16'h1100; // CLKRC: prescaler /1
        init_rom[3]  = 16'h0C00; // COM3: default
        init_rom[4]  = 16'h3E00; // COM14: no PCLK scaling
        init_rom[5]  = 16'h8C02; // RGB444: RGB565
        init_rom[6]  = 16'h0400; // COM1: no CCIR656
        init_rom[7]  = 16'h4010; // COM15: RGB565 full range
        init_rom[8]  = 16'h3A04; // TSLB: auto output window
        init_rom[9]  = 16'h1430; // COM9: AGC ceiling x4
        init_rom[10] = 16'h4FB3; // MTX1
        init_rom[11] = 16'h50B3; // MTX2
        init_rom[12] = 16'h5100; // MTX3
        init_rom[13] = 16'h523D; // MTX4
        init_rom[14] = 16'h53A7; // MTX5
        init_rom[15] = 16'h54E4; // MTX6
        init_rom[16] = 16'h589E; // MTXS
        init_rom[17] = 16'h6900; // GFIX
        init_rom[18] = 16'h1500; // COM10: VSYNC active high
        init_rom[19] = 16'hFFFF; // end marker
    end

    // FSM
    reg [4:0]  rom_idx;
    reg [6:0]  bit_idx;
    reg [26:0] data_shift;  // {addr(8), reg(8), val(8)} + control bits
    reg        sio_d_reg;
    reg        sio_d_oe;    // output enable

    assign sio_d = sio_d_oe ? sio_d_reg : 1'bz;

    localparam S_IDLE   = 3'd0,
               S_START  = 3'd1,
               S_DATA   = 3'd2,
               S_STOP   = 3'd3,
               S_WAIT   = 3'd4,
               S_DONE   = 3'd5;

    reg [2:0] state;
    reg       sccb_clk_prev;

    wire sccb_rise = (sccb_clk && !sccb_clk_prev);
    wire sccb_fall = (!sccb_clk && sccb_clk_prev);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state        <= S_IDLE;
            rom_idx      <= 0;
            bit_idx      <= 0;
            sio_c        <= 1;
            sio_d_reg    <= 1;
            sio_d_oe     <= 1;
            config_done  <= 0;
            sccb_clk_prev<= 0;
        end else begin
            sccb_clk_prev <= sccb_clk;

            case (state)
                S_IDLE: begin
                    sio_c     <= 1;
                    sio_d_reg <= 1;
                    sio_d_oe  <= 1;
                    if (init_rom[rom_idx] != 16'hFFFF) begin
                        // Load: addr(8) + don't-care(1) + reg(8) + dc(1) + val(8) + dc(1)
                        data_shift <= {OV7670_ADDR, 1'b1,
                                       init_rom[rom_idx][15:8], 1'b1,
                                       init_rom[rom_idx][7:0],  1'b1};
                        bit_idx <= 27;
                        state   <= S_START;
                    end else begin
                        config_done <= 1;
                        state       <= S_DONE;
                    end
                end

                S_START: begin
                    if (sccb_fall) begin
                        sio_d_reg <= 0; // SDA low while SCL high = START
                        state     <= S_DATA;
                    end
                end

                S_DATA: begin
                    sio_c <= sccb_clk;
                    if (sccb_fall) begin
                        sio_d_reg <= data_shift[26];
                        data_shift <= {data_shift[25:0], 1'b0};
                        if (bit_idx == 0) state <= S_STOP;
                        else bit_idx <= bit_idx - 1;
                    end
                end

                S_STOP: begin
                    if (sccb_rise) begin
                        sio_d_reg <= 0;
                    end else if (sccb_fall) begin
                        sio_d_reg <= 1; // SDA high while SCL high = STOP
                        rom_idx   <= rom_idx + 1;
                        state     <= S_WAIT;
                    end
                end

                S_WAIT: begin
                    // Small inter-frame gap (~1ms)
                    if (sccb_cnt == 0 && sccb_clk) state <= S_IDLE;
                end

                S_DONE: begin
                    config_done <= 1;
                end
            endcase
        end
    end

endmodule
