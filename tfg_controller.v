module tfg_controller (
    input  wire       clk,
    input  wire       reset,
    input  wire       ignition,
    input  wire       crank_tick,
    input  wire [1:0] load,
    input  wire       overheat,
    output reg  [1:0] mode,
    output reg  [1:0] boost,
    output wire [1:0] turbo_en,
    output reg  [2:0] fire
);
    localparam OFF = 2'b00, CRANK = 2'b01, RUN = 2'b10, TRIP = 2'b11;
    localparam BYPASS = 2'b00, SINGLE = 2'b01, TWIN = 2'b10;
    reg [1:0] crank_count;
    reg [2:0] sector;
    reg [1:0] load_counter;
    reg [1:0] load_down_counter;

    // Implement the controller here. Preserve the module interface above.

    always@(posedge clk) begin
        fire <= 3'b000;
        if (reset == 1) begin
            mode <= OFF;
            crank_count <= OFF;
            sector <= 3'b000;
            load_counter <= OFF;
            load_down_counter <= OFF;
            boost <= BYPASS;
        end
        else if (mode == TRIP) begin
            mode <= TRIP;
            crank_count <= OFF;
            sector <= 3'b000;
            load_counter <= OFF;
            load_down_counter <= OFF;
            boost <= BYPASS;
        end
        else if (ignition == 0) begin
            mode <= OFF;
            crank_count <= OFF;
            sector <= 3'b000;
            load_counter <= OFF;
            load_down_counter <= OFF;
            boost <= BYPASS;
        end
        else if (overheat == 1) begin
            mode <= TRIP;
            crank_count <= OFF;
            sector <= 3'b000;
            load_counter <= OFF;
            load_down_counter <= OFF;
            boost <= BYPASS;
        end
        // in case none of the previous conditions hold, here are case-based mode change
        else begin
            case(mode)
                OFF: begin 
                    mode <= CRANK;
                    crank_count <= OFF;
                    sector <= 3'b000;
                    load_counter <= OFF;
                    load_down_counter <= OFF;
                    boost <= BYPASS;
                end
                /*
                    - this section is responsible for the cases of the CRANK mode; the guidelines specify that the engine must have 3 crank turns before running; 
                    - a crank turn only counts when the crank_tick is active;
                    - on the third turn, the counters nulls and the mode turns to run;
                */
                CRANK: begin 
                    boost <= BYPASS;
                    load_counter <= OFF;
                    load_down_counter <= OFF;
                    if (crank_tick == 0) begin 
                        mode <= CRANK;
                    end
                    else begin
                        case(crank_count)
                            2'b00: begin
                                crank_count <= 2'b01;
                                mode <= CRANK;
                            end
                            2'b01: begin
                                crank_count <= 2'b10;
                                mode <= CRANK;
                            end
                            2'b10: begin
                                crank_count <= OFF;
                                mode <= RUN;
                                sector <= 3'b000;
                                load_counter <= OFF;
                            end
                            default: begin 
                                mode <= OFF;
                                crank_count <= OFF;
                            end
                        endcase
                    end
                end
                RUN: begin 
                    if (crank_tick == 0) begin
                        mode <= RUN;
                        fire <= 3'b000;
                    end
                    else begin
                        case(sector)
                            3'b000: begin
                                fire <= 3'b001;
                                sector <= sector + 1;
                            end
                            3'b001: begin
                                fire <= 3'b000;
                                sector <= sector + 1;
                            end
                            3'b010: begin
                                fire <= 3'b010;
                                sector <= sector + 1;
                            end
                            3'b011: begin
                                fire <= 3'b000;
                                sector <= sector + 1;
                            end
                            3'b100: begin
                                fire <= 3'b100;
                                sector <= sector + 1;
                            end
                            3'b101: begin
                                fire <= 3'b000;
                                sector <= 3'b000;
                            end
                            default: begin
                                mode <= OFF;
                                fire <= 3'b000;
                                sector <= 3'b000;
                                crank_count <= OFF;
                                load_counter <= OFF;
                                load_down_counter <= OFF;
                                boost <= BYPASS;
                            end
                        endcase
                    end
                    /*
                        - this section is responsible for the turbo stage changes in RUN;
                        - load_counter counts the samples for the next higher stage and load_down_counter counts the samples for the lower stage;
                        - the load is sampled on every RUN edge, even when crank_tick is inactive;
                        - on a stage change, both counters null;
                    */
                    if (sector <= 3'b101) begin
                        case(boost)
                            BYPASS: begin
                                load_down_counter <= OFF;
                                if (load == 2'b00) begin
                                    load_counter <= OFF;
                                end
                                else begin
                                    if (load_counter == 2'b01) begin
                                        boost <= SINGLE;
                                        load_counter <= OFF;
                                    end
                                    else begin
                                        load_counter <= load_counter + 1;
                                    end
                                end
                            end
                            SINGLE: begin
                                if (load == 2'b11) begin
                                    load_down_counter <= OFF;
                                    if (load_counter == 2'b10) begin
                                        boost <= TWIN;
                                        load_counter <= OFF;
                                    end
                                    else begin
                                        load_counter <= load_counter + 1;
                                    end
                                end
                                else if (load == 2'b00) begin
                                    load_counter <= OFF;
                                    if (load_down_counter == 2'b01) begin
                                        boost <= BYPASS;
                                        load_down_counter <= OFF;
                                    end
                                    else begin
                                        load_down_counter <= load_down_counter + 1;
                                    end
                                end
                                else begin
                                    load_counter <= OFF;
                                    load_down_counter <= OFF;
                                end
                            end
                            TWIN: begin
                                load_counter <= OFF;
                                if (load == 2'b00 || load == 2'b01) begin
                                    if (load_down_counter == 2'b01) begin
                                        boost <= SINGLE;
                                        load_down_counter <= OFF;
                                    end
                                    else begin
                                        load_down_counter <= load_down_counter + 1;
                                    end
                                end
                                else begin
                                    load_down_counter <= OFF;
                                end
                            end
                            default: begin
                                boost <= BYPASS;
                                load_counter <= OFF;
                                load_down_counter <= OFF;
                            end
                        endcase
                    end
                end 
                TRIP: begin 
                    mode <= TRIP;
                    load_counter <= OFF;
                    load_down_counter <= OFF;
                    boost <= BYPASS;
                end
                default: begin 
                    mode <= OFF;
                    crank_count <= OFF;
                    sector <= 3'b000;
                    load_counter <= OFF;
                    load_down_counter <= OFF;
                    boost <= BYPASS;
                end
            endcase
        end
    end
    // continous assignment for this variable outside of always since it's defined as a wire rather than a register
    assign turbo_en = (boost == SINGLE) ? 2'b01 : (boost == TWIN) ? 2'b11 : 2'b00;

endmodule
