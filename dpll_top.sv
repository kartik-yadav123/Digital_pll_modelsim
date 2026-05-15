`timescale 1ns / 1ps

module dpll_top #(
    parameter int ACC_WIDTH     = 32,
    parameter int CTRL_WIDTH    = 16,
    parameter int LOCK_THRESH   = 255,
    parameter logic [ACC_WIDTH-1:0] NOMINAL_FREQ = 32'd429496729
)(
    input  logic sys_clk,
    input  logic ref_clk,
    input  logic rst_n,
    input  logic enable,
    input  logic [7:0] div_ratio,
    
    input  logic signed [15:0] kp,
    input  logic signed [15:0] ki,
    
    output logic out_clk,
    output logic lock
);

    // Internal signals
    logic ref_edge;
    logic fb_edge;
    logic signed [2:0] pfd_error;
    logic signed [CTRL_WIDTH-1:0] dco_ctrl;
    logic fb_clk;

    // -------------------------------
    // Reference Clock Synchronizer
    // -------------------------------
    logic ref_sync1, ref_sync2;

    always_ff @(posedge sys_clk or negedge rst_n) begin
        if (!rst_n) begin
            ref_sync1 <= 0;
            ref_sync2 <= 0;
        end else begin
            ref_sync1 <= ref_clk;
            ref_sync2 <= ref_sync1;
        end
    end

    // ? Correct rising edge detection
    assign ref_edge = ref_sync1 & ~ref_sync2;

    // -------------------------------
    // Feedback Clock Synchronizer
    // -------------------------------
    logic fb_sync1, fb_sync2;

    always_ff @(posedge sys_clk or negedge rst_n) begin
        if (!rst_n) begin
            fb_sync1 <= 0;
            fb_sync2 <= 0;
        end else begin
            fb_sync1 <= fb_clk;
            fb_sync2 <= fb_sync1;
        end
    end

    // ? Correct rising edge detection
    assign fb_edge = fb_sync1 & ~fb_sync2;

    // -------------------------------
    // Module Instantiations
    // -------------------------------

    dpll_pfd u_pfd (
        .sys_clk    (sys_clk),
        .rst_n      (rst_n),
        .enable     (enable),
        .ref_edge   (ref_edge),
        .fb_edge    (fb_edge),
        .error      (pfd_error)
    );

    dpll_loop_filter #(
        .CTRL_WIDTH (CTRL_WIDTH)
    ) u_dlf (
        .sys_clk    (sys_clk),
        .rst_n      (rst_n),
        .enable     (enable),
        .error      (pfd_error),
        .kp         (kp),
        .ki         (ki),
        .dco_ctrl   (dco_ctrl)
    );

    dpll_dco #(
        .ACC_WIDTH  (ACC_WIDTH),
        .CTRL_WIDTH (CTRL_WIDTH)
    ) u_dco (
        .sys_clk    (sys_clk),
        .rst_n      (rst_n),
        .enable     (enable),
        .nom_freq   (NOMINAL_FREQ),
        .dco_ctrl   (dco_ctrl),
        .out_clk    (out_clk)
    );

    dpll_divider u_div (
        .sys_clk    (sys_clk),
        .rst_n      (rst_n),
        .enable     (enable),
        .out_clk    (out_clk),
        .div_ratio  (div_ratio),
        .fb_clk     (fb_clk)
    );

    dpll_lock_detect #(
        .THRESHOLD  (LOCK_THRESH)
    ) u_lock_detect (
        .sys_clk    (sys_clk),
        .rst_n      (rst_n),
        .enable     (enable),
        .pfd_error  (pfd_error),
        .lock       (lock)
    );

endmodule