module dpll_lock_detect #(
    parameter int THRESHOLD = 255,
    parameter int TOLERANCE = 1   // Accept small error
)(
    input  logic sys_clk,
    input  logic rst_n,
    input  logic enable,
    input  logic signed [2:0] pfd_error,
    output logic lock
);

    logic [15:0] lock_counter;

    // Absolute value of error
    logic [2:0] abs_error;
    assign abs_error = (pfd_error < 0) ? -pfd_error : pfd_error;

    always_ff @(posedge sys_clk or negedge rst_n) begin
        if (!rst_n) begin
            lock_counter <= 0;
            lock         <= 0;
        end 
        else if (enable) begin

            // ? Within acceptable phase error
            if (abs_error <= TOLERANCE) begin
                if (lock_counter < THRESHOLD)
                    lock_counter <= lock_counter + 1;
            end 
            else begin
                // ? Faster decay for robustness
                if (lock_counter > 2)
                    lock_counter <= lock_counter - 2;
                else
                    lock_counter <= 0;
            end

            // ? Lock decision (combinational style behavior)
            lock <= (lock_counter >= THRESHOLD);

        end
    end

endmodule