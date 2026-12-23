# Asynchronous FIFO (SystemVerilog)

A dual-clock FIFO (8-bit data, 16 entries) with Gray-coded pointers crossing clock domains
through 2-flop synchronizers. Verified in QuestaSim 2024.1 with a self-checking scoreboard,
assertions, coverage, and a 21-run regression.

## Files

```
rtl/   reset_sync, gray_sync, fifo_write_ctrl, fifo_read_ctrl, fifo_mem, async_fifo
tb/    tb_async_fifo.sv (testbench), fifo_assertions.sv (assertions)
sim/   compile.do, run.do, regress.do, wave.do
results/   regress.log, merged_report.txt, merged.ucdb, waves.wlf, waveforms/
```

## How it works

- **Pointers:** (ADDR_WIDTH+1)-bit binary pointers with Gray copies. Only the Gray pointer crosses
  clock domains, so a sampled value is always the old or new pointer, never a mix.
- **Flags:** `empty` = next read Gray pointer equals the synchronized write pointer. `full` = next
  write Gray pointer equals the synchronized read pointer with its top two bits inverted. Both are registered.
- **Safe but conservative:** each side sees the other's pointer two clocks late, so a flag can stay set a
  little longer than needed, but the FIFO can never overflow or underflow.
- **Reset:** asserts asynchronously, releases synchronously in each clock domain.
- **`r_data`** updates only on an accepted read, so it is X until the first read.

## Run (from `sim/`)

```
vsim -c -do "do compile.do; quit -f"
vsim -c -do "do run.do; quit -f"                                 # one run: RHALF=7, SEED=1
vsim -c -do "do regress.do; quit -f" > ..\results\regress.log    # 21 runs + merged coverage
vsim -view ../results/waves.wlf -do wave.do                      # view waveforms
```

`+RHALF=<ns>` sets the read-clock half period (whole ns); `+SEED=<n>` seeds the random traffic.

## Verification

- **Tests:** fill and drain with blocked write and read attempts, reset while full, reset during
  active traffic, 400 cycles of random traffic.
- **Scoreboard:** reference queue compares every accepted read and flags overflow and underflow.
- **Assertions (both domains):** reset state, pointer advances only on accepted transfers,
  Gray encoding, at most one Gray bit changes per cycle, no unknown values.
- **Regression:** read periods of 2, 4, 6, 14, 22, 40 and 100 ns against a 10 ns write clock, 3 seeds each.

| Result | Value |
|---|---|
| Regression | 21 of 21 pass |
| Assertions | 10 of 10, 0 failures |
| Covergroup (occupancy) | 100% |
| Cover points (blocked write / blocked read / write wrap / read wrap) | 2590 / 3479 / 258 / 223 hits |
| Statement, branch, expression (RTL) | 100% |

**Bug-injection check:** removing the `!full` guard was caught at 255 ns by `check_step`;
restoring it passes again.

## Waveforms

**1. `empty` falls after the first write** (write about 85 ns, synchronized pointer about 105 ns, `empty` falls about 119.5 ns)

![empty falls](results/waveforms/01_empty_falls.png)

**2. `full` rises at 16 entries; the extra write is blocked** (`w_en=1`, `write_accept=0`)

![full rises](results/waveforms/02_full_rises_blocked_write.png)

**3. Reset during active traffic** (asserts asynchronously, releases on separate clock edges in each domain)

![reset mid traffic](results/waveforms/03_reset_mid_traffic.png)

## Limitations

- Simulation cannot show metastability. Real CDC safety needs timing constraints and a CDC review.
- Coverage shows what was exercised, not correctness. The covergroup is occupancy only, with no crosses.
- Tested only at 8-bit data and 16 entries in QuestaSim 2024.1.
