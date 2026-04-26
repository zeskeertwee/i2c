module i2c_clk#(
    parameter integer CLK_DIV_4 = 250
)(
    input clk,
    input reset,

    output reg [1:0] phase,
    output reg phase_change
);
    reg [$clog2(CLK_DIV_4):0] cnt;

    always @(posedge clk) begin
        if (reset) begin
            phase <= 2'd0;
            cnt <= 0;
            phase_change <= 1;
        end else begin
            cnt <= cnt + 1;
            phase_change <= 0;

            if (cnt == CLK_DIV_4 - 1) begin
                phase <= phase + 1;
                cnt <= 0;
                phase_change <= 1;
            end
        end
    end
endmodule