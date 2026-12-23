# run.do - run from the sim/ folder (after compile.do)
vsim -c -coverage -voptargs="+acc" -onfinish stop \
     -wlf ../results/waves.wlf \
     work.tb_async_fifo +RHALF=7 +SEED=1
log -r /*
run -all
coverage save ../results/cov_rhalf7_seed1.ucdb
