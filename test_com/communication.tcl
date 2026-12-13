
# ==========================================
# communication.tcl
# PC <-> Cyclone II FPGA
# USB-Blaster + Virtual JTAG
# ==========================================

# Find USB-Blaster
set hardware_name ""

foreach hw [get_hardware_names] {
    if {[string match "USB-Blaster*" $hw]} {
        set hardware_name $hw
        break
    }
}

if {$hardware_name eq ""} {
    error "USB-Blaster not found!"
}

puts "Hardware: $hardware_name"


# Find FPGA
set device_name ""

foreach dev [get_device_names -hardware_name $hardware_name] {
    if {[string match "@1*" $dev]} {
        set device_name $dev
        break
    }
}

if {$device_name eq ""} {
    error "FPGA not found in JTAG chain!"
}

puts "FPGA: $device_name"


# Open connection
open_device -hardware_name $hardware_name \
            -device_name $device_name

# Read input file
set input_file [open "input.txt" r]
set binary_input [string trim [read $input_file]]
close $input_file

# Validate 4-bit binary input
if {![regexp {^[01]{4}$} $binary_input]} {
    close_device
    error "Input must contain exactly 4 binary bits!"
}

# Convert binary to integer
scan $binary_input %b input_value

puts "Input: $binary_input"
puts "Decimal: $input_value"


# ==========================================
# WRITE INPUT TO FPGA
# ==========================================

device_lock -timeout 10000

# Select WRITE instruction (01)
device_virtual_ir_shift \
    -instance_index 0 \
    -ir_value 1 \
    -no_captured_ir_value

# Send 5-bit data
set input_hex [format "%X" $input_value]

device_virtual_dr_shift \
    -instance_index 0 \
    -length 5 \
    -dr_value $input_hex \
    -value_in_hex

device_unlock

puts "Input sent to FPGA!"


# ==========================================
# READ RESULT FROM FPGA
# ==========================================

device_lock -timeout 10000

# Select READ instruction (10)
device_virtual_ir_shift \
    -instance_index 0 \
    -ir_value 2 \
    -no_captured_ir_value

# Read 5-bit result
set raw_result [device_virtual_dr_shift \
    -instance_index 0 \
    -length 5 \
    -value_in_hex]

device_unlock

# Convert hexadecimal result to decimal
scan $raw_result %x result

puts "FPGA result (hex): $raw_result"
puts "FPGA result (decimal): $result"

# Save result for C++
set output_file [open "result.txt" w]
puts $output_file $result
close $output_file

# Close JTAG connection
close_device

puts "Communication completed!"
