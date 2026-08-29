`timescale 1ns/1ps

module smart_elevator_tb;

    // ---------------- INPUTS ----------------

    reg clk;
    reg rst;

    reg floor1_btn;
    reg floor2_btn;
    reg floor3_btn;
    reg floor4_btn;

    reg emergency_stop;
    reg door_sensor;


    // ---------------- OUTPUTS ----------------

    wire moving_up;
    wire moving_down;
    wire door_open;
    wire emergency_active;
    wire [2:0] display_status;
    wire [2:0] current_floor;


    // ---------------- DUT ----------------

    smart_elevator DUT (
        .clk(clk),
        .rst(rst),

        .floor1_btn(floor1_btn),
        .floor2_btn(floor2_btn),
        .floor3_btn(floor3_btn),
        .floor4_btn(floor4_btn),

        .emergency_stop(emergency_stop),
        .door_sensor(door_sensor),

        .moving_up(moving_up),
        .moving_down(moving_down),
        .door_open(door_open),
        .emergency_active(emergency_active),
        .display_status(display_status),
        .current_floor(current_floor)
    );


    // ---------------- CLOCK ----------------

    initial begin
        clk = 0;

        forever #1 clk = ~clk;
    end


    // ---------------- WAVEFORM DUMP ----------------
    // Records every signal change to output.vcd so it can be opened in
    // GTKWave for a visual view, instead of only reading the $monitor
    // text log. The second argument to $dumpvars is this testbench
    // module's own name (smart_elevator_tb) - passing 0 as the first
    // argument means "dump everything inside this module, including
    // signals inside DUT", not just the top level.

    initial begin
        $dumpfile("output.vcd");
        $dumpvars(0, smart_elevator_tb);
    end


    // ---------------- TESTS ----------------

    initial begin

        // Initial values
        rst = 1;

        floor1_btn = 0;
        floor2_btn = 0;
        floor3_btn = 0;
        floor4_btn = 0;

        emergency_stop = 0;
        door_sensor = 0;


        // ---------------- RESET ----------------

        #2;
        rst = 0;


        // ==================================================
        // TEST 1: NORMAL REQUEST
        // Floor 1 -> Floor 4
        // ==================================================

        @(posedge clk);
        floor4_btn = 1;

        @(posedge clk);
        floor4_btn = 0;

        // Wait for elevator to reach Floor 4
        repeat(20) @(posedge clk);


        // ==================================================
        // TEST 2: MULTIPLE REQUEST
        // Request Floor 1 and Floor 4 together
        // ==================================================

        @(posedge clk);
        floor1_btn = 1;
        floor4_btn = 1;

        @(posedge clk);
        floor1_btn = 0;
        floor4_btn = 0;

        repeat(30) @(posedge clk);


        // ==================================================
        // TEST 3: NEW REQUEST WHILE MOVING
        // ==================================================

        @(posedge clk);
        floor3_btn = 1;

        @(posedge clk);
        floor3_btn = 0;

        // Let elevator actually start moving
        repeat(3) @(posedge clk);

        // New request while elevator is moving
        floor4_btn = 1;

        @(posedge clk);
        floor4_btn = 0;

        repeat(30) @(posedge clk);


        // ==================================================
        // TEST 4: REQUEST AHEAD + REQUEST BEHIND
        // ==================================================

        // Request Floor 3 first
        @(posedge clk);
        floor3_btn = 1;

        @(posedge clk);
        floor3_btn = 0;

        // Let elevator start moving
        repeat(3) @(posedge clk);

        // Floor 4 is ahead, Floor 1 is behind
        floor4_btn = 1;
        floor1_btn = 1;

        @(posedge clk);
        floor4_btn = 0;
        floor1_btn = 0;

        repeat(30) @(posedge clk);


        // ==================================================
        // TEST 5: EMERGENCY WHILE MOVING
        // ==================================================

        @(posedge clk);
        floor4_btn = 1;

        @(posedge clk);
        floor4_btn = 0;

        // Let elevator move
        repeat(3) @(posedge clk);

        // Emergency!
        emergency_stop = 1;

        repeat(5) @(posedge clk);

        // Emergency cleared
        emergency_stop = 0;

        repeat(15) @(posedge clk);


        // ==================================================
        // TEST 6: DOOR SENSOR
        // ==================================================

        // Request a nearby floor
        @(posedge clk);
        floor2_btn = 1;

        @(posedge clk);
        floor2_btn = 0;

        // Wait until elevator reaches floor
        repeat(20) @(posedge clk);

        // Object detected at door
        door_sensor = 1;

        repeat(5) @(posedge clk);

        // Object removed
        door_sensor = 0;

        repeat(10) @(posedge clk);


        // ==================================================
        // END SIMULATION
        // ==================================================

        $finish;

    end


    // ---------------- MONITOR ----------------

    initial begin

        $monitor(
            "TIME=%0t | CLK=%b | STATE=%0d | FLOOR=%0d | UP=%b | DOWN=%b | DOOR=%b | EMERGENCY_STOP_IN=%b | EMERGENCY_ACTIVE=%b | SENSOR=%b",
            $time,
            clk,
            DUT.state,
            current_floor,
            moving_up,
            moving_down,
            door_open,
            emergency_stop,
            emergency_active,
            door_sensor
        );

    end

endmodule