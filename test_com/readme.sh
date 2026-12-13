# compile_top
# generate output_files/top.sof
quartus_sh --flow compile top
#programm FPGA
quartus_pgm -c "USB-Blaster" -m JTAG -o "P;output_files/top.sof"
# the tcl communication
quartus_stp -t communication.tcl
#see the result
cat result.txt