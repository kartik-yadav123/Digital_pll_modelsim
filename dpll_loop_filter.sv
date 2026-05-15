module dpll_loop_filter #(
    parameter int CTRL_WIDTH = 16,
    parameter int FRAC_BITS  = 8
)(
    input  logic sys_clk,
    input  logic rst_n,
    input  logic enable,
    input  logic signed [2:0] error,
    input  logic signed [15:0] kp,
    input  logic signed [15:0] ki,
    output logic signed [CTRL_WIDTH-1:0] dco_ctrl
);

    logic signed [31:0] integral_acc;
    logic signed [31:0] proportional_term;
    logic signed [31:0] integral_term;
    logic signed [31:0] next_integral;
    logic signed [31:0] pre_sat_ctrl;

    localparam signed [31:0] CTRL_MAX =  32'sd32767;
    localparam signed [31:0] CTRL_MIN = -32'sd32768;

    always_comb begin
        // Fixed-point scaling
        proportional_term = (error * kp) >>> FRAC_BITS;
        integral_term     = (error * ki) >>> FRAC_BITS;

        next_integral     = integral_acc + integral_term;

        // ? Use updated integral
        pre_sat_ctrl      = proportional_term + next_integral;
    end

    always_ff @(posedge sys_clk or negedge rst_n) begin
        if (!rst_n) begin
            integral_acc <= 0;
            dco_ctrl     <= 0;
        end 
        else if (enable) begin

            // ? Conditional integration (anti-windup)
            if ((pre_sat_ctrl <= CTRL_MAX) && (pre_sat_ctrl >= CTRL_MIN))
                integral_acc <= next_integral;

            // ? Output saturation
            if (pre_sat_ctrl > CTRL_MAX)
                dco_ctrl <= CTRL_MAX[CTRL_WIDTH-1:0];
            else if (pre_sat_ctrl < CTRL_MIN)
                dco_ctrl <= CTRL_MIN[CTRL_WIDTH-1:0];
            else
                dco_ctrl <= pre_sat_ctrl[CTRL_WIDTH-1:0];
        end
    end

endmodule