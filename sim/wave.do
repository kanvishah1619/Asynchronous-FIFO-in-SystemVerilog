# wave.do - signal setup for the async FIFO waveforms
quietly WaveActivateNextPane {} 0
delete wave *

add wave -noupdate -divider {Resets}
add wave -noupdate /tb_async_fifo/arst_n
add wave -noupdate /tb_async_fifo/dut/wrst_n
add wave -noupdate /tb_async_fifo/dut/rrst_n

add wave -noupdate -divider {Write domain (wclk)}
add wave -noupdate /tb_async_fifo/wclk
add wave -noupdate /tb_async_fifo/w_en
add wave -noupdate -radix hexadecimal /tb_async_fifo/w_data
add wave -noupdate /tb_async_fifo/dut/write_accept
add wave -noupdate /tb_async_fifo/full
add wave -noupdate -radix unsigned /tb_async_fifo/dut/writer/wbin
add wave -noupdate -radix binary /tb_async_fifo/dut/wgray
add wave -noupdate -radix binary /tb_async_fifo/dut/rgray_sync2

add wave -noupdate -divider {Read domain (rclk)}
add wave -noupdate /tb_async_fifo/rclk
add wave -noupdate /tb_async_fifo/r_en
add wave -noupdate /tb_async_fifo/dut/read_accept
add wave -noupdate /tb_async_fifo/empty
add wave -noupdate -radix hexadecimal /tb_async_fifo/r_data
add wave -noupdate -radix unsigned /tb_async_fifo/dut/reader/rbin
add wave -noupdate -radix binary /tb_async_fifo/dut/rgray
add wave -noupdate -radix binary /tb_async_fifo/dut/wgray_sync2

add wave -noupdate -divider {Scoreboard}
add wave -noupdate -radix unsigned /tb_async_fifo/writes
add wave -noupdate -radix unsigned /tb_async_fifo/reads

configure wave -namecolwidth 220
configure wave -valuecolwidth 80
wave zoom full