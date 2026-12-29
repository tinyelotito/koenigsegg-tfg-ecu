`timescale 1ns/1ps
module tb_public;
    reg clk = 0;
    reg reset, ignition, crank_tick, overheat;
    reg [1:0] load;
    wire [1:0] mode, boost, turbo_en;
    wire [2:0] fire;
    tfg_controller dut (.clk(clk), .reset(reset), .ignition(ignition),
        .crank_tick(crank_tick), .load(load), .overheat(overheat),
        .mode(mode), .boost(boost), .turbo_en(turbo_en), .fire(fire));
    always #5 clk = ~clk;

    integer edge_no = 0;
    reg [8:0] previous;
    task step(input r, k, t, input [1:0] d, input h,
              input [1:0] m, b, enables, input [2:0] f);
        reg [8:0] expected;
        begin
            @(negedge clk);
            {reset, ignition, crank_tick, load, overheat} = {r,k,t,d,h};
            #1;
            if (edge_no > 0 && {mode,boost,turbo_en,fire} !== previous)
                $fatal(1, "Outputs changed before rising edge %0d", edge_no+1);
            @(posedge clk); #1;
            edge_no = edge_no + 1;
            expected = {m,b,enables,f};
            if ({mode,boost,turbo_en,fire} !== expected)
                $fatal(1, "Edge %0d: got %b/%b/%b/%b, expected %b/%b/%b/%b",
                    edge_no,mode,boost,turbo_en,fire,m,b,enables,f);
            previous = expected;
        end
    endtask

    initial begin
        if ($test$plusargs("wave")) begin
            $dumpfile("tfg_public.vcd");
            $dumpvars(0,tb_public);
        end
        // Inputs: reset, ignition, crank_tick, load, overheat.
        // Expected outputs: mode, boost, turbo_en, fire.
        step(1,1,1,3,1, 0,0,0,0);
        step(0,1,1,3,0, 1,0,0,0);
        step(0,1,1,3,0, 1,0,0,0);
        step(0,1,0,3,0, 1,0,0,0);
        step(0,1,1,3,0, 1,0,0,0);
        step(0,1,1,3,0, 2,0,0,0);
        step(0,1,1,3,0, 2,0,0,1);
        step(0,1,1,3,0, 2,1,1,0);
        step(0,1,0,3,0, 2,1,1,0);
        step(0,1,1,3,0, 2,1,1,2);
        step(0,1,1,3,0, 2,2,3,0);
        step(0,1,1,0,0, 2,2,3,4);
        step(0,1,1,1,0, 2,1,1,0);
        step(0,1,1,2,0, 2,1,1,1);
        step(0,1,1,3,1, 3,0,0,0);
        step(0,0,0,0,0, 3,0,0,0);
        step(1,1,1,3,1, 0,0,0,0);
        // Optional trace extension for Figures 4 and 5 in the handout.
        if ($test$plusargs("examples")) begin
            step(0,1,0,0,0, 1,0,0,0);
            step(0,1,1,0,0, 1,0,0,0);
            step(0,1,1,0,0, 1,0,0,0);
            step(0,1,1,0,0, 2,0,0,0);
            step(0,1,0,1,0, 2,0,0,0);
            step(0,1,0,2,0, 2,1,1,0);
            step(0,1,0,3,0, 2,1,1,0);
            step(0,1,0,3,0, 2,1,1,0);
            step(0,1,0,0,0, 2,1,1,0);
            step(0,1,0,3,0, 2,1,1,0);
            step(0,1,0,3,0, 2,1,1,0);
            step(0,1,0,3,0, 2,2,3,0);
            step(0,1,0,1,0, 2,2,3,0);
            step(0,1,0,0,0, 2,1,1,0);
            step(0,1,1,3,1, 3,0,0,0);
            step(0,0,0,0,0, 3,0,0,0);
            step(0,1,0,0,0, 3,0,0,0);
            step(1,1,1,3,1, 0,0,0,0);
            step(0,1,1,0,0, 1,0,0,0);
            step(0,1,1,0,0, 1,0,0,0);
        end
        $display("PASS: %0d public clock edges",edge_no);
        $finish;
    end
endmodule
