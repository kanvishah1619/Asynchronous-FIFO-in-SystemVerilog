module tb_async_fifo;
    timeunit 1ns;
    timeprecision 1ps;
    localparam int A=4, DEPTH=1<<A;
    bit wclk, rclk, arst_n=1, w_en, r_en;
    logic [7:0] w_data, r_data;
    logic full, empty;
    async_fifo #(.ADDR_WIDTH(A), .DATA_WIDTH(8)) dut (.*);

    fifo_assertions #(.A(A), .RESET_FLAG(0)) write_checks (
        .clk(wclk), .rst_n(dut.wrst_n), .accept(w_en && !full),
        .flag(full), .binary_ptr(dut.writer.wbin), .gray_ptr(dut.wgray));
    fifo_assertions #(.A(A), .RESET_FLAG(1)) read_checks (
        .clk(rclk), .rst_n(dut.rrst_n), .accept(r_en && !empty),
        .flag(empty), .binary_ptr(dut.reader.rbin), .gray_ptr(dut.rgray));

    // Integer-ns write edges and half-ns read edges keep queue updates ordered.
    always #5ns wclk = !wclk;
    initial begin
        int half_ns;
        if (!$value$plusargs("RHALF=%d",half_ns)) half_ns=7;
        if (half_ns<1) $fatal(1,"RHALF must be positive");
        #500ps;
        forever #(half_ns * 1ns) rclk = !rclk;
    end

    logic [7:0] expected[$];
    int writes, reads, discarded, mid_resets, seed;
    covergroup occupancy_cg with function sample(int count);
        cp_count: coverpoint count {
            bins empty_slot={0}; bins partial={[1:14]};
            bins near_full={15}; bins at_capacity={16};
        }
    endgroup
    occupancy_cg occupancy = new;
    blocked_write: cover property (@(posedge wclk) dut.wrst_n && w_en && full);
    blocked_read: cover property (@(posedge rclk) dut.rrst_n && r_en && empty);
    write_wrap: cover property (@(posedge wclk) dut.write_accept && (&dut.waddr));
    read_wrap: cover property (@(posedge rclk) dut.read_accept && (&dut.raddr));

    always @(posedge wclk) if (dut.wrst_n && w_en && !full) begin
        if (expected.size() >= DEPTH) $fatal(1,"Overflow");
        expected.push_back(w_data);
        writes++;
        occupancy.sample(expected.size());
    end

    always @(posedge rclk) begin
        logic [7:0] want;
        if (dut.rrst_n && r_en && !empty) begin
            if (!expected.size()) $fatal(1,"Underflow");
            want=expected.pop_front();
            reads++;
            occupancy.sample(expected.size());
            #1ps; // Registered data is available after the NBA update.
            if (r_data !== want)
                $fatal(1,"Read %0d expected %h got %h",reads,want,r_data);
        end
    end

    task automatic reset_fifo();
        #100ps;
        arst_n=0;
        discarded += expected.size();
        expected.delete();
        repeat(4) @(negedge rclk);
        if ({full,empty} !== 2'b01) $fatal(1,"Reset flags");
        arst_n=1;
        wait(dut.wrst_n && dut.rrst_n);
    endtask

    // Reset while both sides are actively driving traffic and data is in flight.
    // Reads are held off until the FIFO has built up data (so this works for any
    // clock ratio), then released so both sides are active when reset hits. The
    // drivers keep toggling w_en/r_en through the reset; the DUT must ignore them
    // and the scoreboard must discard exactly what was in the FIFO.
    task automatic reset_during_traffic();
        bit stop = 0, hold_reads = 1;
        int discards_pre;
        fork
            begin
                while (!stop) begin
                    @(negedge wclk);
                    w_en=$urandom_range(1); w_data=$urandom;
                end
            end
            begin
                while (!stop) begin
                    @(negedge rclk);
                    r_en = hold_reads ? 1'b0 : $urandom_range(1);
                end
            end
            begin
                wait(expected.size() >= 10);  // data in flight
                @(negedge wclk);
                hold_reads = 0;               // reads become active
                @(negedge wclk);              // keep reset clear of clock edges
                mid_resets++;
                discards_pre = discarded;
                reset_fifo();
                if (discarded - discards_pre < 3) $fatal(1,"Reset did not hit in-flight data");
                repeat(100) @(negedge wclk);  // traffic continues after release
                stop = 1;
            end
        join
        @(negedge wclk); w_en=0;
        drain();
    endtask

    task automatic fill(input int count, input int base);
        repeat(count) begin
            @(negedge wclk);
            if (full !== 0) $fatal(1,"Early full");
            w_en=1;
            w_data=base++;
        end
        @(negedge wclk);
        w_en=0;
    endtask

    task automatic drain();
        wait(!empty || expected.size()==0);
        @(negedge rclk);
        r_en=1;
        while(expected.size()!=0) @(negedge rclk);
        if (empty !== 1) $fatal(1,"Missing empty after last word");
        @(negedge rclk); // Exercise blocked read.
        r_en=0;
    endtask

    initial begin
        if ($value$plusargs("SEED=%d", seed)) void'($urandom(seed)); // reproducible random runs
        reset_fifo();
        repeat(3) begin
            fill(DEPTH,writes);
            if (full !== 1 || expected.size()!=DEPTH) $fatal(1,"Capacity");
            w_en=1; w_data=8'hEE;
            @(negedge wclk);
            w_en=0;
            drain();
            repeat(4) @(negedge wclk);
        end
        fill(5,32);
        reset_fifo();
        fill(DEPTH,100);                       // reset while completely full
        if (full !== 1) $fatal(1,"Expected full before reset");
        reset_fifo();                          // full must clear
        fill(1,165);
        drain();
        fork
            begin
                repeat(400) begin
                    @(negedge wclk);
                    w_en=$urandom_range(1);
                    w_data=$urandom;
                end
                @(negedge wclk); w_en=0;
            end
            begin
                repeat(400) begin
                    @(negedge rclk); r_en=$urandom_range(1);
                end
                @(negedge rclk); r_en=0;
            end
        join
        drain();
        reset_during_traffic();
        if (reads+discarded!=writes || discarded<5+DEPTH || mid_resets!=1) $fatal(1,"Accounting");
        $display("PASS writes=%0d reads=%0d reset_discarded=%0d midtraffic_resets=%0d occupancy_cov=%0.1f%%",
                 writes,reads,discarded,mid_resets,occupancy.get_inst_coverage());
        $finish;
    end
    initial #1ms $fatal(1,"Timeout");
endmodule
