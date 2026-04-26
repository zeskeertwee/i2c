module ADAU1761_sequencer#(
    parameter integer CLK_DIV_4 = 250
)(
    input clk,
    input reset,

    output busy,
    output error,
    output [3:0] rom_cnt_r,
    output finished,

    inout sda,
    inout scl
);
    localparam [2:0] TX_ADDR = 3'd1;
    localparam [2:0] TX_ADDRH = 3'd2;
    localparam [2:0] TX_ADDRL = 3'd3;
    localparam [2:0] TX_DATA = 3'd4;
    localparam [2:0] NEXT_CONF = 3'd5;
    localparam [2:0] FINISHED = 3'd6;

    reg [2:0] state;
    reg [3:0] rom_cnt;

    reg wait_for_busy;

    reg [7:0] data;
    reg data_valid;
    reg send_start;
    reg send_stop;

    wire i2c_busy;
    wire i2c_error;

    i2c_top #(.CLK_DIV_4(CLK_DIV_4)) i2c_top1  (
        .clk(clk),
        .reset(reset),
        .data(data),
        .valid(data_valid),
        .send_start(send_start),
        .send_stop(send_stop),
        .busy(i2c_busy),
        .error(i2c_error),
        .sda(sda),
        .scl(scl)
    );

    reg [23:0] conf_data;

    always @(*) begin
        case (rom_cnt)
            4'd0:  conf_data = {16'h4000, 8'h01}; // Core Clock Enable
            4'd1:  conf_data = {16'h401C, 8'h0B}; // L-Input Mixer (Unmute LINN)
            4'd2:  conf_data = {16'h401E, 8'h0B}; // R-Input Mixer (Unmute RINN)
            4'd3:  conf_data = {16'h4029, 8'h03}; // L-Input Mixer to L-Playback Mixer (Bypass)
            4'd4:  conf_data = {16'h4023, 8'hE7}; // R-Input Mixer to R-Playback Mixer (Bypass)
            4'd5:  conf_data = {16'h4024, 8'hF3}; // L-HP Vol/Enable
            default: conf_data = 24'h000000;
        endcase
    end

    always @(posedge clk) begin
        if (reset) begin
            state <= TX_ADDR;
            rom_cnt <= 3'd0;
            wait_for_busy <= 0;
            data_valid <= 0;
            data <= 8'h00;
            send_start <= 0;
            send_stop <= 0;
        end else begin
            case (state) 
                TX_ADDR, TX_ADDRH, TX_ADDRL, TX_DATA: begin
                    if (~i2c_busy && ~data_valid && ~wait_for_busy) begin
                        data_valid <= 1;
                        wait_for_busy <= 1;
                        case (state)
                            TX_ADDR: begin data <= {7'h76, 1'b0}; send_start <= 1; send_stop <= 0; end
                            TX_ADDRH: begin data <= conf_data[23:16]; send_start <= 0; send_stop <= 0; end
                            TX_ADDRL: begin data <= conf_data[15:8]; send_start <= 0; send_stop <= 0; end
                            TX_DATA: begin data <= conf_data[7:0]; send_start <= 0; send_stop <= 1; end
                        endcase
                    end

                    if (i2c_busy && data_valid) data_valid <= 0;

                    if (~i2c_busy && ~data_valid && wait_for_busy) begin
                        wait_for_busy <= 0;
                        case (state)
                            TX_ADDR: state <= TX_ADDRH;
                            TX_ADDRH: state <= TX_ADDRL;
                            TX_ADDRL: state <= TX_DATA;
                            TX_DATA: state <= NEXT_CONF;
                        endcase
                    end
                end
                NEXT_CONF: begin
                    if (rom_cnt == 4'd5) state <= FINISHED;
                    else begin
                        rom_cnt <= rom_cnt + 1;
                        state <= TX_ADDR;
                    end
                end
            endcase
        end
    end

    assign busy = ~(state == FINISHED);
    assign error = state == i2c_error;
    assign rom_cnt_r = rom_cnt;
    assign finished = state == FINISHED;
endmodule