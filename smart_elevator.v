module smart_elevator(
    input clk,
    input rst,

    // Floor buttons
    input floor1_btn,
    input floor2_btn,
    input floor3_btn,
    input floor4_btn,

    // Emergency and door safety (from Version 5)
    input emergency_stop,
    input door_sensor,

    output reg moving_up,
    output reg moving_down,
    output reg door_open,
    output reg emergency_active,
    output reg [2:0] display_status,
    output reg [2:0] current_floor
);


// ---------------- FSM STATES ----------------

parameter IDLE            = 4'b0000;
parameter MOVE_UP         = 4'b0001;
parameter MOVE_DOWN       = 4'b0010;
parameter DOOR_OPEN       = 4'b0011;
parameter DOOR_CLOSE      = 4'b0100;
parameter EMERGENCY       = 4'b0101;
parameter EMERGENCY_STOP  = 4'b0110;

parameter FLOOR_TIME = 5;
parameter DOOR_TIME  = 5;


// ---------------- DISPLAY STATUS ----------------

parameter IDLE_DISPLAY      = 3'b000;
parameter MOVING_UP         = 3'b001;
parameter MOVING_DOWN       = 3'b010;
parameter DOOR_OPENING      = 3'b011;
parameter DOOR_CLOSING      = 3'b100;
parameter EMERGENCY_DISPLAY = 3'b101;


// ---------------- STATE REGISTERS ----------------

reg [3:0] state, next_state;
reg [3:0] floor_timer;
reg [3:0] door_timer;


// ---------------- EMERGENCY DIRECTION (Version 5) ----------------

reg emergency_direction;


// ---------------- REQUEST MEMORY (Version 4) ----------------

reg floor1_requested;
reg floor2_requested;
reg floor3_requested;
reg floor4_requested;


// ---------------- DIRECTION MEMORY (Version 6) ----------------
// 1 = elevator's committed direction is UP
// 0 = elevator's committed direction is DOWN
// Written only when IDLE decides to start moving (or reverse).
// Frozen at all other times, same principle as target_floor in V4
// and emergency_direction in V5: don't touch it mid-trip.

reg direction;


// ---------------- REQUEST-POSITION LOGIC (Version 6) ----------------
// Three plain facts, recomputed fresh every cycle from current_floor
// and the four request flags. No memory needed here - these are not
// registers, just combinational "is this true right now" signals.

reg request_here;
reg request_above;
reg request_below;

// request_here: is the floor I'm standing on right now requested?
always @(*) begin
    request_here = 0;
    case (current_floor)
        3'd1: request_here = floor1_requested;
        3'd2: request_here = floor2_requested;
        3'd3: request_here = floor3_requested;
        3'd4: request_here = floor4_requested;
    endcase
end

// request_above: is any floor strictly above current_floor requested?
always @(*) begin
    request_above = 0;
    case (current_floor)
        3'd1: request_above = floor2_requested || floor3_requested || floor4_requested;
        3'd2: request_above = floor3_requested || floor4_requested;
        3'd3: request_above = floor4_requested;
        3'd4: request_above = 0; // nothing above the top floor
    endcase
end

// request_below: is any floor strictly below current_floor requested?
always @(*) begin
    request_below = 0;
    case (current_floor)
        3'd1: request_below = 0; // nothing below the bottom floor
        3'd2: request_below = floor1_requested;
        3'd3: request_below = floor1_requested || floor2_requested;
        3'd4: request_below = floor1_requested || floor2_requested || floor3_requested;
    endcase
end


// ---------------- CURRENT STATE UPDATE ----------------

always @(posedge clk or posedge rst) begin
    if (rst)
        state <= IDLE;
    else
        state <= next_state;
end


// ---------------- DIRECTION MEMORY UPDATE (Version 6) ----------------
// Only IDLE ever decides to launch a fresh trip (see next-state logic below),
// so this is the only place direction gets rewritten.

always @(posedge clk or posedge rst) begin

    if (rst)
        direction <= 1; // default UP; harmless even at floor 1 (see design notes)

    else if (state == IDLE && next_state == MOVE_UP)
        direction <= 1;

    else if (state == IDLE && next_state == MOVE_DOWN)
        direction <= 0;

end


// ---------------- EMERGENCY DIRECTION MEMORY (Version 5) ----------------

always @(posedge clk or posedge rst) begin

    if (rst)
        emergency_direction <= 0;

    else if (emergency_stop && state == MOVE_UP)
        emergency_direction <= 1;

    else if (emergency_stop && state == MOVE_DOWN)
        emergency_direction <= 0;

end


// ---------------- CURRENT FLOOR UPDATE AND FLOOR TIMER ----------------

always @(posedge clk or posedge rst) begin

    if (rst) begin
        floor_timer <= 0;
        current_floor <= 3'b001;
    end

    else if (state == MOVE_UP || state == MOVE_DOWN || state == EMERGENCY) begin

        if (floor_timer == FLOOR_TIME - 1) begin

            floor_timer <= 0;

            if (state == MOVE_UP)
                current_floor <= current_floor + 1;

            else if (state == MOVE_DOWN)
                current_floor <= current_floor - 1;

            else if (state == EMERGENCY) begin
                if (emergency_direction == 1)
                    current_floor <= current_floor + 1;
                else
                    current_floor <= current_floor - 1;
            end

        end

        else begin
            floor_timer <= floor_timer + 1;
        end

    end

    else begin
        floor_timer <= 0;
    end

end


// ---------------- DOOR TIMER ----------------

always @(posedge clk or posedge rst) begin

    if (rst)
        door_timer <= 0;

    else if (state == DOOR_OPEN && door_sensor == 0 && emergency_stop == 0) begin

        if (door_timer == DOOR_TIME - 1)
            door_timer <= 0;
        else
            door_timer <= door_timer + 1;

    end

    else
        door_timer <= 0;

end


// ---------------- REQUEST MEMORY (Version 4) ----------------
// Unchanged in spirit from V4/V5 - clearing still happens on DOOR_CLOSE.
// Since target_floor no longer exists in Version 6, we clear using
// current_floor instead (request_here already told us this was the
// floor being served).

always @(posedge clk or posedge rst) begin
    if (rst)
        floor1_requested <= 0;
    else if (floor1_btn)
        floor1_requested <= 1;
    else if (state == DOOR_CLOSE && current_floor == 3'd1)
        floor1_requested <= 0;
end

always @(posedge clk or posedge rst) begin
    if (rst)
        floor2_requested <= 0;
    else if (floor2_btn)
        floor2_requested <= 1;
    else if (state == DOOR_CLOSE && current_floor == 3'd2)
        floor2_requested <= 0;
end

always @(posedge clk or posedge rst) begin
    if (rst)
        floor3_requested <= 0;
    else if (floor3_btn)
        floor3_requested <= 1;
    else if (state == DOOR_CLOSE && current_floor == 3'd3)
        floor3_requested <= 0;
end

always @(posedge clk or posedge rst) begin
    if (rst)
        floor4_requested <= 0;
    else if (floor4_btn)
        floor4_requested <= 1;
    else if (state == DOOR_CLOSE && current_floor == 3'd4)
        floor4_requested <= 0;
end


// ---------------- NEXT STATE LOGIC ----------------

always @(*) begin

    next_state = state;

    case (state)

        IDLE: begin

            if (emergency_stop)
                next_state = EMERGENCY_STOP;

            else if (request_here)
                next_state = DOOR_OPEN;

            else if (direction == 1 && request_above)
                next_state = MOVE_UP;

            else if (direction == 0 && request_below)
                next_state = MOVE_DOWN;

            else if (direction == 1 && request_below)
                next_state = MOVE_DOWN;

            else if (direction == 0 && request_above)
                next_state = MOVE_UP;

            else
                next_state = IDLE;

        end


        MOVE_UP: begin

            if (emergency_stop)
                next_state = EMERGENCY;

            else if (request_here)
                next_state = DOOR_OPEN;

            else if (request_above)
                next_state = MOVE_UP;

            else
                // Structurally unreachable: IDLE only ever enters MOVE_UP
                // when request_above was true, and nothing clears a flag
                // while moving. Kept as a safe fallback in case that
                // assumption is ever violated.
                next_state = MOVE_UP;

        end


        MOVE_DOWN: begin

            if (emergency_stop)
                next_state = EMERGENCY;

            else if (request_here)
                next_state = DOOR_OPEN;

            else if (request_below)
                next_state = MOVE_DOWN;

            else
                next_state = MOVE_DOWN;

        end


        EMERGENCY: begin

            if (floor_timer == FLOOR_TIME - 1)
                next_state = EMERGENCY_STOP;
            else
                next_state = EMERGENCY;

        end


        EMERGENCY_STOP: begin

            next_state = DOOR_OPEN;

        end


        DOOR_OPEN: begin

            if (door_sensor == 1)
                next_state = DOOR_OPEN;

            else if (emergency_stop == 1)
                next_state = DOOR_OPEN;

            else if (door_timer == DOOR_TIME - 1)
                next_state = DOOR_CLOSE;

            else
                next_state = DOOR_OPEN;

        end


        DOOR_CLOSE: begin

            if (door_sensor == 1)
                next_state = DOOR_OPEN;

            else if (emergency_stop == 1)
                next_state = DOOR_OPEN;

            else
                next_state = IDLE;

        end


        default: begin
            next_state = IDLE;
        end

    endcase

end


// ---------------- ELEVATOR OUTPUT LOGIC ----------------

always @(*) begin

    moving_up = 0;
    moving_down = 0;
    door_open = 0;
    emergency_active = 0;

    case (state)

        MOVE_UP:        moving_up = 1;
        MOVE_DOWN:      moving_down = 1;
        DOOR_OPEN:      door_open = 1;
        EMERGENCY:      emergency_active = 1;
        EMERGENCY_STOP: emergency_active = 1;

    endcase

end


// ---------------- DISPLAY STATUS LOGIC ----------------


always @(*) begin

    display_status = IDLE_DISPLAY;

    case (state)

        MOVE_UP:        display_status = MOVING_UP;
        MOVE_DOWN:      display_status = MOVING_DOWN;
        DOOR_OPEN:      display_status = DOOR_OPENING;
        DOOR_CLOSE:     display_status = DOOR_CLOSING;
        EMERGENCY:      display_status = EMERGENCY_DISPLAY;
        EMERGENCY_STOP: display_status = EMERGENCY_DISPLAY;
        IDLE:           display_status = IDLE_DISPLAY;
        default:        display_status = IDLE_DISPLAY;

    endcase

end


endmodule
