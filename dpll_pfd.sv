module dpll_pfd (
    input  logic sys_clk,
    input  logic rst_n,
    input  logic enable,
    input  logic ref_edge,
    input  logic fb_edge,
    output logic signed [2:0] error   // +1, -1, 0
);

    // Synchronizers
    logic ref_sync1, ref_sync2;
    logic fb_sync1,  fb_sync2;

    // Edge detection
    logic ref_rising, fb_rising;

    // UP/DOWN signals
    logic up, down;

    // -------------------------------
    // Input Synchronization (2-FF)
    // -------------------------------
    always_ff @(posedge sys_clk or negedge rst_n) begin
        if (!rst_n) begin
            ref_sync1 <= 0;
            ref_sync2 <= 0;
            fb_sync1  <= 0;
            fb_sync2  <= 0;
        end else begin
            ref_sync1 <= ref_edge;
            ref_sync2 <= ref_sync1;

            fb_sync1  <= fb_edge;
            fb_sync2  <= fb_sync1;
        end
    end

    // -------------------------------
    // Rising Edge Detection
    // -------------------------------
    assign ref_rising = ref_sync1 & ~ref_sync2;
    assign fb_rising  = fb_sync1  & ~fb_sync2;

    // -------------------------------
    // PFD UP/DOWN Logic
    // -------------------------------
    always_ff @(posedge sys_clk or negedge rst_n) begin
        if (!rst_n) begin
            up   <= 1'b0;
            down <= 1'b0;
        end 
        else if (enable) begin

            // Set on rising edges
            if (ref_rising) up <= 1'b1;
            if (fb_rising)  down <= 1'b1;

            // Reset when both asserted
            if (up && down) begin
                up   <= 1'b0;
                down <= 1'b0;
            end
        end
    end

    // -------------------------------
    // Error Encoding
    // -------------------------------
    always_comb begin
        if (up && !down)      
            error = 3'sd1;   // Speed up
        else if (!up && down) 
            error = -3'sd1;  // Slow down
        else                  
            error = 3'sd0;   // Hold
    end

endmodule