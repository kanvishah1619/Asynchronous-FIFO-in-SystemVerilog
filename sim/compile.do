# compile.do - run from the sim/ folder
if {[file exists work]} { vdel -lib work -all }
vlib work
vmap work work

# RTL, with code coverage enabled (branch, condition, expression, statement, FSM)
vlog -sv -work work -cover bcesf \
    ../rtl/reset_sync.sv \
    ../rtl/gray_sync.sv \
    ../rtl/fifo_write_ctrl.sv \
    ../rtl/fifo_read_ctrl.sv \
    ../rtl/fifo_mem.sv \
    ../rtl/async_fifo.sv

# Testbench and assertions, without code coverage
vlog -sv -work work \
    ../tb/fifo_assertions.sv \
    ../tb/tb_async_fifo.sv