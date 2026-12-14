# Launch from the project root: do run_sim/run.do
onerror {quit -code 1}

# ModelSim resolves entries in files.f from the simulation source directory.
cd run_sim
if {![file isdirectory work]} {
    vlib work
}

vlog -sv -f files.f
vsim -voptargs=+acc -onfinish stop work.tb_spi_ip
add wave sim:/tb_spi_ip/clk sim:/tb_spi_ip/rst
add wave -divider "Avalon-MM"
add wave -radix hexadecimal sim:/tb_spi_ip/avalon/*
add wave -divider "SPI"
add wave sim:/tb_spi_ip/dut/core/ss_n sim:/tb_spi_ip/dut/core/sclk
add wave sim:/tb_spi_ip/dut/core/mosi sim:/tb_spi_ip/dut/core/miso
add wave sim:/tb_spi_ip/ready sim:/tb_spi_ip/busy sim:/tb_spi_ip/done sim:/tb_spi_ip/irq
run -all
cd ..
