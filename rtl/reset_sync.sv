// Reset synchronizer: asserts asynchronously, releases synchronously to clk.
module reset_sync(input logic clk, arst_n, output logic rst_n);
    (* ASYNC_REG = "TRUE" *) logic [1:0] stages;
    always_ff @(posedge clk or negedge arst_n)
        if (!arst_n) stages <= '0;
        else stages <= {stages[0], 1'b1};
    assign rst_n = stages[1];
endmodule
