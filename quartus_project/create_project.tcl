
# Creation du projet Quartus
package require ::quartus::project

project_new systolic_jtag -overwrite

# FPGA cible
set_global_assignment -name FAMILY "Cyclone II"
set_global_assignment -name DEVICE EP2C5T144C8

# Module principal
set_global_assignment -name TOP_LEVEL_ENTITY systolic_array_top

# Fichiers Verilog
set_global_assignment -name VERILOG_FILE ../systolic_array_top.v

set_global_assignment -name VERILOG_FILE ../MAC/PE.v
set_global_assignment -name VERILOG_FILE ../MAC/mac.v

set_global_assignment -name VERILOG_FILE ../addition/fullad.v
set_global_assignment -name VERILOG_FILE ../addition/fulladder8.v
set_global_assignment -name VERILOG_FILE ../addition/fulladder12.v

set_global_assignment -name VERILOG_FILE ../multiplication/multiplier4.v

# Horloge de la carte
set_location_assignment PIN_17 -to CLOCK_50

project_close
