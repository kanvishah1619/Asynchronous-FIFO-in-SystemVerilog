// DATA_WIDTH >= 1, ADDR_WIDTH >= 1; depth = 2**ADDR_WIDTH.
module async_fifo #(parameter int DATA_WIDTH=8, ADDR_WIDTH=4)(
    input logic wclk, rclk, arst_n, w_en, r_en,
    input logic [DATA_WIDTH-1:0] w_data,
    output logic [DATA_WIDTH-1:0] r_data,
    output logic full, empty
);
    logic wrst_n, rrst_n, write_accept, read_accept;
    logic [ADDR_WIDTH-1:0] waddr, raddr;
    logic [ADDR_WIDTH:0] wgray, rgray, wgray_sync2, rgray_sync2;

    reset_sync write_reset (.clk(wclk), .arst_n, .rst_n(wrst_n));
    reset_sync read_reset  (.clk(rclk), .arst_n, .rst_n(rrst_n));

    gray_sync #(.WIDTH(ADDR_WIDTH+1)) to_reader (
        .clk(rclk), .rst_n(rrst_n), .gray_in(wgray), .gray_out(wgray_sync2));
    gray_sync #(.WIDTH(ADDR_WIDTH+1)) to_writer (
        .clk(wclk), .rst_n(wrst_n), .gray_in(rgray), .gray_out(rgray_sync2));

    fifo_write_ctrl #(.ADDR_WIDTH(ADDR_WIDTH)) writer (
        .wclk, .wrst_n, .w_en, .rgray_sync2, .wgray, .waddr, .write_accept, .full);
    fifo_read_ctrl #(.ADDR_WIDTH(ADDR_WIDTH)) reader (
        .rclk, .rrst_n, .r_en, .wgray_sync2, .rgray, .raddr, .read_accept, .empty);
    fifo_mem #(.DATA_WIDTH(DATA_WIDTH), .ADDR_WIDTH(ADDR_WIDTH)) storage (
        .wclk, .rclk, .write_accept, .read_accept, .waddr, .raddr, .w_data, .r_data);
endmodule
