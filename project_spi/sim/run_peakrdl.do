onerror {quit -code 1}
if {![file isdirectory work]} {vlib work}
vlog -sv -f files_peakrdl.f
vsim -voptargs=+acc -onfinish stop work.tb_spi_stand
add wave sim:/tb_spi_stand/stand/bus/* sim:/tb_spi_stand/stand/start_work sim:/tb_spi_stand/stand/rom_addr sim:/tb_spi_stand/stand/rom_word sim:/tb_spi_stand/stand/irq sim:/tb_spi_stand/stand/fifo_push sim:/tb_spi_stand/busy sim:/tb_spi_stand/done sim:/tb_spi_stand/data sim:/tb_spi_stand/count sim:/tb_spi_stand/stand/dut/core/core/ss_n sim:/tb_spi_stand/stand/dut/core/core/sclk sim:/tb_spi_stand/stand/dut/core/core/mosi sim:/tb_spi_stand/stand/dut/core/core/miso
run -all
