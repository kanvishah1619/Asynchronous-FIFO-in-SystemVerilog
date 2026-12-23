// Write-domain controller: binary/Gray write pointer, write address, registered full.
module fifo_write_ctrl #(parameter int ADDR_WIDTH=4)(
    input logic wclk, wrst_n, w_en,
    input logic [ADDR_WIDTH:0] rgray_sync2,
    output logic [ADDR_WIDTH:0] wgray,
    output logic [ADDR_WIDTH-1:0] waddr,
    output logic write_accept, full
);
    logic [ADDR_WIDTH:0] wbin, bin_next, gray_next;
    // Full = write Gray pointer equals the read Gray pointer with its two MSBs
    // inverted (writer is exactly one lap ahead). Built from two single-bit
    // terms so it is also correct for ADDR_WIDTH = 1.
    localparam logic [ADDR_WIDTH:0] FULL_MASK =
        ((ADDR_WIDTH+1)'(1) << ADDR_WIDTH) | ((ADDR_WIDTH+1)'(1) << (ADDR_WIDTH-1));

    assign write_accept = wrst_n && w_en && !full;
    assign waddr = wbin[ADDR_WIDTH-1:0];
    assign bin_next = wbin + write_accept;
    assign gray_next = bin_next ^ (bin_next >> 1);

    always_ff @(posedge wclk or negedge wrst_n) begin
        if (!wrst_n) begin
            wbin <= '0;
            wgray <= '0;
            full <= 1'b0;
        end else begin
            wbin <= bin_next;
            wgray <= gray_next;
            full <= (gray_next == (rgray_sync2 ^ FULL_MASK));
        end
    end
endmodule
