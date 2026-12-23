// Dual-clock memory: write port on wclk, registered read port on rclk.
module fifo_mem #(parameter int DATA_WIDTH=8, ADDR_WIDTH=4)(
    input logic wclk, rclk, write_accept, read_accept,
    input logic [ADDR_WIDTH-1:0] waddr, raddr,
    input logic [DATA_WIDTH-1:0] w_data,
    output logic [DATA_WIDTH-1:0] r_data
);
    logic [DATA_WIDTH-1:0] mem [0:(1<<ADDR_WIDTH)-1];
    always_ff @(posedge wclk)
        if (write_accept) mem[waddr] <= w_data;
    // Valid after an accepted read; otherwise holds the last value.
    always_ff @(posedge rclk)
        if (read_accept) r_data <= mem[raddr];
endmodule
