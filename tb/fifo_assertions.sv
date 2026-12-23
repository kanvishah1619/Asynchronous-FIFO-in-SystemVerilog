// Instantiate once per domain. accept is derived from the external interface.
module fifo_assertions #(parameter int A=4, parameter bit RESET_FLAG=0)(
    input logic clk, rst_n, accept, flag,
    input logic [A:0] binary_ptr, gray_ptr
);
    check_reset: assert property (@(posedge clk)
        !rst_n |-> (binary_ptr == 0 && gray_ptr == 0 && flag == RESET_FLAG))
        else $fatal(1,"%m reset state");
    // A transfer only counts if the domain was out of reset on that edge. Without
    // the rst_n term, an edge where reset releases while the enable is still high
    // (accept=1, but the DUT correctly ignores it) would be a false failure.
    check_step: assert property (@(posedge clk) disable iff (!rst_n)
        1'b1 |=> binary_ptr == (A+1)'($past(binary_ptr) + $past(accept && rst_n)))
        else $fatal(1,"%m incorrect pointer advance");
    check_gray: assert property (@(posedge clk) disable iff (!rst_n)
        gray_ptr == (binary_ptr ^ (binary_ptr >> 1)))
        else $fatal(1,"%m incorrect Gray encoding");
    check_transition: assert property (@(posedge clk) disable iff (!rst_n)
        1'b1 |=> $onehot0(gray_ptr ^ $past(gray_ptr)))
        else $fatal(1,"%m multiple Gray bits changed");
    known: assert property (@(posedge clk) disable iff (!rst_n)
        !$isunknown({binary_ptr, gray_ptr, flag}))
        else $fatal(1,"%m unknown control state");
endmodule
