# regress.do - clock-ratio x seed regression with merged coverage
foreach rhalf {1 2 3 7 11 20 50} {
  foreach seed {1 2 3} {
    set tag "rhalf${rhalf}_seed${seed}"
    puts "=== RUN $tag ==="
    vsim -c -coverage -onfinish stop work.tb_async_fifo +RHALF=$rhalf +SEED=$seed
    run -all
    coverage save ../results/cov_${tag}.ucdb
    quit -sim
  }
}

# Merge all runs into one database
set files [glob ../results/cov_rhalf*_seed*.ucdb]
catch {exec vcover merge ../results/merged.ucdb {*}$files} msg
puts $msg
puts "=== REGRESSION DONE ==="