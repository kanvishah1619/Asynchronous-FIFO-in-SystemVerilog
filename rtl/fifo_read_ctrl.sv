// Read-domain controller: binary/Gray read pointer, read address, registered empty.
// empty = next read Gray pointer equals the synchronized write Gray pointer.
module fifo_read_ctrl #(parameter int ADDR_WIDTH=4)(
    input logic rclk, rrst_n, r_en,
    input logic [ADDR_WIDTH:0] wgray_sync2,
    output logic [ADDR_WIDTH:0] rgray,
    output logic [ADDR_WIDTH-1:0] raddr,
    output logic read_accept, empty
);
    logic [ADDR_WIDTH:0] rbin, bin_next, gray_next;

    assign read_accept = rrst_n && r_en && !empty;
    assign raddr = rbin[ADDR_WIDTH-1:0];
    assign bin_next = rbin + read_accept;
    assign gray_next = bin_next ^ (bin_next >> 1);

    always_ff @(posedge rclk or negedge rrst_n) begin
        if (!rrst_n) begin
            rbin <= '0;
            rgray <= '0;
            empty <= 1'b1;
        end else begin
            rbin <= bin_next;
            rgray <= gray_next;
            empty <= (gray_next == wgray_sync2);
        end
    end
endmodule
