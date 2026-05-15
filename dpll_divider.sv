module dpll_divider (
    input  logic sys_clk,
    input  logic rst_n,
    input  logic enable,
    input  logic out_clk,
    input  logic [7:0] div_ratio,
    output logic fb_clk
);

    logic [7:0] count;
    logic out_clk_sync1, out_clk_sync2;

    // Synchronizer (VERY IMPORTANT)
    always_ff @(posedge sys_clk) begin
        out_clk_sync1 <= out_clk;
        out_clk_sync2 <= out_clk_sync1;
    end

    wire out_clk_rising = out_clk_sync1 & ~out_clk_sync2;

    always_ff @(posedge sys_clk or negedge rst_n) begin
        if (!rst_n) begin
            count  <= 0;
            fb_clk <= 0;
        end 
        else if (enable) begin
            if (out_clk_rising) begin
                if (count == div_ratio - 1) begin
                    count  <= 0;
                    fb_clk <= 1'b1;   // pulse output
                end else begin
                    count  <= count + 1;
                    fb_clk <= 1'b0;
                end
            end else begin
                fb_clk <= 1'b0;
            end
        end
    end

endmodule