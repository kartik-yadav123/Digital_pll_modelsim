module dpll_dco #(
    parameter int ACC_WIDTH  = 32,
    parameter int CTRL_WIDTH = 16
)(
    input  logic sys_clk,
    input  logic rst_n,
    input  logic enable,
    input  logic [ACC_WIDTH-1:0] nom_freq,
    input  logic signed [CTRL_WIDTH-1:0] dco_ctrl,
    output logic out_clk
);

    logic [ACC_WIDTH-1:0] phase_acc;
    logic signed [ACC_WIDTH-1:0] sign_ext_ctrl;
    logic signed [ACC_WIDTH:0] freq_word; // extra bit for overflow protection

    // -------------------------------
    // Sign extend control
    // -------------------------------
    assign sign_ext_ctrl = {{(ACC_WIDTH-CTRL_WIDTH){dco_ctrl[CTRL_WIDTH-1]}}, dco_ctrl};

    // -------------------------------
    // Safe frequency word computation
    // -------------------------------
    always_comb begin
        freq_word = $signed({1'b0, nom_freq}) + sign_ext_ctrl;

        // ? Clamp to valid range (no negative freq)
        if (freq_word < 0)
            freq_word = 0;
        else if (freq_word > $signed({1'b0, {ACC_WIDTH{1'b1}}}))
            freq_word = $signed({1'b0, {ACC_WIDTH{1'b1}}});
    end

    // -------------------------------
    // Phase Accumulator
    // -------------------------------
    always_ff @(posedge sys_clk or negedge rst_n) begin
        if (!rst_n) begin
            phase_acc <= 0;
        end 
        else if (enable) begin
            phase_acc <= phase_acc + freq_word[ACC_WIDTH-1:0];
        end
    end

    // -------------------------------
    // Output Clock Generation
    // -------------------------------
    always_ff @(posedge sys_clk or negedge rst_n) begin
        if (!rst_n)
            out_clk <= 0;
        else
            out_clk <= phase_acc[ACC_WIDTH-1]; // MSB output
    end

endmodule