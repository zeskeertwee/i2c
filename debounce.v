module debounce #(
    parameter integer DEBOUNCEN = 1250000
) (
    input btn,
    input clk,
    input reset,
    output reg signal
);
    reg [$clog2(DEBOUNCEN):0] counter;

    always @(posedge clk) begin
        if (reset) begin
            counter <= 0;
        end else if (btn && counter < DEBOUNCEN) counter <= counter + 1;
        else if (!btn) counter <= 0;

        if (counter == DEBOUNCEN) signal <= 1;
        else signal <= 0;
    end
endmodule