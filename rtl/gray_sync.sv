// Two-flop synchronizer for a Gray-coded pointer (only one bit changes per source
// clock, so a sampled value is always the old or the new pointer, never a mix).
module gray_sync #(parameter int WIDTH = 5)(
    input logic clk, rst_n,
    input logic [WIDTH-1:0] gray_in,
    output logic [WIDTH-1:0] gray_out
);
    (* ASYNC_REG = "TRUE" *) logic [WIDTH-1:0] stage1, stage2;
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            stage1 <= '0;
            stage2 <= '0;
        end else begin
            stage1 <= gray_in;
            stage2 <= stage1;
        end
    end
    assign gray_out = stage2;
endmodule
