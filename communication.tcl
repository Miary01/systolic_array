# PC <-> Cyclone II communication using USB-Blaster and Virtual JTAG.
# Run from the directory containing data.txt and this script:
#   quartus_stp -t communication.tcl

proc fail {message} {
    puts stderr "ERROR: $message"
    return -code error $message
}

proc main {} {
    set input_path "data.txt"
    set output_path "output.txt"

    # Read and validate exactly 32 four-bit binary values.
    if {![file exists $input_path]} {
        fail "Cannot find $input_path in [pwd]"
    }
    set f [open $input_path r]
    set raw [read $f]
    close $f

    set values {}
    foreach line [split $raw "\n"] {
        set line [string trim $line]
        if {$line eq ""} { continue }
        if {![regexp {^[01]{4}$} $line]} {
            fail "Invalid data line '$line'. Every non-empty line must contain exactly 4 bits."
        }
        # Tcl expr accepts 0b...; scan's %b conversion is not supported.
        lappend values [expr 0b$line]
    }
    if {[llength $values] != 32} {
        fail "data.txt must contain exactly 32 four-bit values; found [llength $values]."
    }

    # Pack values so the first line is the least-significant nibble.
    # Build hex a nibble at a time to avoid Tcl integer-width/format issues.
    set input_hex ""
    for {set i 31} {$i >= 0} {incr i -1} {
        append input_hex [format "%X" [lindex $values $i]]
    }

    # Find the USB-Blaster.
    set hardware_name ""
    foreach hw [get_hardware_names] {
        if {[string match "USB-Blaster*" $hw]} {
            set hardware_name $hw
            break
        }
    }
    if {$hardware_name eq ""} {
        fail "USB-Blaster not found. Check the cable, driver and JTAG permissions."
    }

    # Find the FPGA in the JTAG chain.
    set device_name ""
    foreach dev [get_device_names -hardware_name $hardware_name] {
        if {[string match "@1*" $dev]} {
            set device_name $dev
            break
        }
    }
    if {$device_name eq ""} {
        fail "No FPGA found at JTAG chain position @1."
    }

    puts "Hardware: $hardware_name"
    puts "FPGA:     $device_name"
    open_device -hardware_name $hardware_name -device_name $device_name

    set locked 0
    set result_code [catch {
        device_lock -timeout 10000
        set locked 1

        # IR=1: write all 32 nibbles (128 bits) into the FPGA input buffer.
        device_virtual_ir_shift -instance_index 0 -ir_value 1 -no_captured_ir_value
        device_virtual_dr_shift \
            -instance_index 0 \
            -length 128 \
            -dr_value $input_hex \
            -value_in_hex
        puts "32 input values transferred."

        # IR=2: Update-DR toggles the start request in the FPGA.
        device_virtual_ir_shift -instance_index 0 -ir_value 2 -no_captured_ir_value
        device_virtual_dr_shift \
            -instance_index 0 \
            -length 1 \
            -dr_value 1 \
            -value_in_hex
        puts "Computation started. Waiting for FPGA..."

        # IR=0: poll the synchronized done flag (bit 0).
        set completed 0
        for {set attempt 0} {$attempt < 500} {incr attempt} {
            device_virtual_ir_shift -instance_index 0 -ir_value 0 -no_captured_ir_value
            set status_hex [device_virtual_dr_shift \
                -instance_index 0 \
                -length 1 \
                -value_in_hex]
            scan $status_hex %x status_value
            if {($status_value & 1) == 1} {
                set completed 1
                break
            }
            after 10
        }
        if {!$completed} {
            fail "FPGA did not assert done within 5 seconds."
        }
        puts "FPGA computation completed."

        # IR=3: read the 16 accumulated results (16 x 12 bits = 192 bits).
        device_virtual_ir_shift -instance_index 0 -ir_value 3 -no_captured_ir_value
        set result_hex [device_virtual_dr_shift \
            -instance_index 0 \
            -length 192 \
            -value_in_hex]
        set result_hex [string toupper [string trim $result_hex]]
        regsub -all {[^0-9A-F]} $result_hex "" result_hex
        if {[string length $result_hex] > 48} {
            set result_hex [string range $result_hex end-47 end]
        }
        while {[string length $result_hex] < 48} {
            set result_hex "0$result_hex"
        }

        # Each 12-bit result is three hex digits. C[0][0] is the low chunk.
        set results {}
        for {set i 0} {$i < 16} {incr i} {
            set start [expr {[string length $result_hex] - 3*($i+1)}]
            set chunk [string range $result_hex $start [expr {$start+2}]]
            scan $chunk %x value
            lappend results $value
        }

        set out [open $output_path w]
        puts $out "A x B = C"
        for {set r 0} {$r < 4} {incr r} {
            set row {}
            for {set c 0} {$c < 4} {incr c} {
                lappend row [lindex $results [expr {$r*4+$c}]]
            }
            puts $out [join $row "\t"]
        }
        close $out
        puts "Result matrix saved to $output_path"

    } result_message result_options]

    if {$locked} {
        device_unlock
    }
    close_device

    if {$result_code != 0} {
        return -options $result_options $result_message
    }
}

if {[catch {main} message options]} {
    puts stderr "Communication failed: $message"
    catch {device_unlock}
    catch {close_device}
    exit 1
}
