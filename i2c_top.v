module i2c_top#(
    parameter integer CLK_DIV_4 = 250
)(
    input clk,
    input reset,
    input [7:0] data,
    input valid,
    input send_start,
    input send_stop,

    output busy,
    output error,
    output sda,
    output scl
);
    localparam [2:0] IDLE = 3'd0;
    localparam [2:0] START = 3'd1;
    localparam [2:0] START_WAIT = 3'd2;
    localparam [2:0] WRITE_BYTE = 3'd3;
    localparam [2:0] GET_ACK = 3'd4;
    localparam [2:0] STOP = 3'd5;
    localparam [2:0] NACK = 3'd6;

    reg [2:0] state;
    reg [2:0] next_state;

    reg [2:0] bit_cnt;
    reg nack_error;

    reg scl_out;
    reg sda_out;
    
    wire [1:0] phase;
    wire phase_change;

    i2c_clk #(.CLK_DIV_4(CLK_DIV_4)) i2c_clk_gen (
        .clk(clk),
        .reset(reset),
        .phase(phase),
        .phase_change(phase_change)
    );

    always @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
            scl_out <= 1;
            sda_out <= 1;
            bit_cnt <= 4'd7;
            nack_error <= 0;
        end else if (phase_change) begin
            case (state)
                IDLE: begin
                    sda_out <= 1;
                    bit_cnt <= 4'd7;
                    nack_error <= 0;

                    if (valid && phase == 3) begin
                        if (send_start) state <= START;
                        else state <= WRITE_BYTE;
                    end
                end
                START: case (phase)
                    2'd0: begin
                        scl_out <= 1;
                        sda_out <= 1;
                    end
                    2'd1: sda_out <= 0;
                    2'd3: begin
                        scl_out <= 0;
                        state <= START_WAIT;
                    end
                endcase
                // we need to wait a whole cycle in the START state so this does that easily.
                START_WAIT: if (phase == 2'd3) state <= WRITE_BYTE;
                WRITE_BYTE: case (phase)
                    2'd0: begin
                        scl_out <= 0;
                        sda_out <= data[bit_cnt];
                    end
                    2'd1: scl_out <= 1;
                    2'd3: begin
                        scl_out <= 0;
                        if (bit_cnt == 0) state <= GET_ACK;
                        else bit_cnt <= bit_cnt - 1;
                    end
                endcase
                GET_ACK: case (phase)
                    2'd0: begin
                        sda_out <= 1;
                        scl_out <= 0;
                    end
                    2'd1: begin
                        scl_out <= 1;
                    end
                    2'd2: if (sda == 1) nack_error <= 1;
                    2'd3: begin
                        scl_out <= 0;
                        if (nack_error) state <= NACK;
                        else if (send_stop) state <= STOP;
                        else state <= IDLE;
                    end
                endcase
                STOP: case (phase)
                    2'd0: begin
                        scl_out <= 0;
                        sda_out <= 0;
                    end
                    2'd1: scl_out <= 1;
                    2'd2: sda_out <= 1;
                    2'd3: state <= IDLE;
                endcase
            endcase
        end
    end

    assign busy = ~(state == IDLE);
    assign error = state == NACK;
    assign sda = sda_out ? 1'bz : 1'b0;
    assign scl = scl_out ? 1'bz : 1'b0;

    pullup(sda);
    pullup(scl);

    wire current_bit;
    assign current_bit = data[bit_cnt];
endmodule