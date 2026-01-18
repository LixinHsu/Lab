module lab7 (
    input  clk, reset, enable,          // pin W16,C16,AA15
    output [2:0] seg7_sel,              // pin AB10,AB11,AA12 
    output [6:0] seg7_out,              // pin AB7,AA7,AB6,AB5,AA9,Y9,AB8 
    output dpt_out, led_com, carry
);
    wire clk_work_slow, clk_work_fast;
    wire [3:0] count_out, count1_out, count0_out;

    assign dpt_out = 1'b0;
    assign led_com = 1'b1;

    // MUX: 選擇顯示哪一位數字
    assign count_out = (seg7_sel == 3'b101) ? count0_out : count1_out;

    // 頻率分頻器
    freq_div  #(21) m1 (clk, reset, clk_work_slow); // slow
    freq_div1 #(17) m2 (clk, reset, clk_work_fast); // fast

    // 計數器
    count_00_99 c99 (clk_work_slow, reset, enable, count1_out, count0_out, carry);

    // BCD 轉七段顯示
    bcd_to_seg7 b2s (count_out, seg7_out);

    // 七段顯示選擇
    seg7_select #(.num_use(2)) u_seg7 (clk_work_fast, reset, seg7_sel);
endmodule


module seg7_select #(parameter num_use=6) (
    input  clk, reset,
    output reg [2:0] seg7_sel
);
    always @(posedge clk or posedge reset) begin
        if (reset)
            seg7_sel <= 3'b101; // 最右邊
        else if (seg7_sel == (6 - num_use))
            seg7_sel <= 3'b101;
        else
            seg7_sel <= seg7_sel - 3'b001; // 左移
    end
endmodule


module bcd_to_seg7 (
    input  [3:0] bcd_in,
    output reg [6:0] seg7
);
    always @(bcd_in) begin
        case (bcd_in)
            4'b0000: seg7 = 7'b1111110; // 0
            4'b0001: seg7 = 7'b0110000; // 1
            4'b0010: seg7 = 7'b1101101; // 2
            4'b0011: seg7 = 7'b1111001; // 3
            4'b0100: seg7 = 7'b0110011; // 4
            4'b0101: seg7 = 7'b1011011; // 5
            4'b0110: seg7 = 7'b1011111; // 6
            4'b0111: seg7 = 7'b1110000; // 7
            4'b1000: seg7 = 7'b1111111; // 8
            4'b1001: seg7 = 7'b1111011; // 9
            default: seg7 = 7'b0000000; 
        endcase
    end
endmodule


module count_0_9 (
    input clk, reset, enable,
    output reg [3:0] count_out,
    output carry
);
    assign carry = (enable && count_out == 4'b1001);

    always @(posedge clk or posedge reset) begin
        if (reset)
            count_out <= 4'b0000;
        else if (enable) begin
            if (count_out == 4'b1001)
                count_out <= 4'b0000;
            else
                count_out <= count_out + 4'b0001;
        end
    end
endmodule


module count_00_99 (
    input clk, reset, enable,
    output [3:0] count1_out, count0_out,
    output carry
);
    wire carry0, carry1;
    assign carry = carry1 & carry0;

    count_0_9 C0 (clk, reset, enable, count0_out, carry0);
    count_0_9 C1 (clk, reset, (enable & carry0), count1_out, carry1);
endmodule


module freq_div #(parameter exp = 20) (
    input clk_in, reset,
    output clk_out
);
    reg [exp-1:0] divider;
    assign clk_out = divider[exp-1];

    always @(posedge clk_in or posedge reset) begin
        if (reset)
            divider <= {exp{1'b0}};
        else
            divider <= divider + 1'b1;
    end
endmodule


module freq_div1 #(parameter exp = 17) (
    input clk_in, reset,
    output clk_out
);
    reg [exp-1:0] divider;
    assign clk_out = divider[exp-1];

    always @(posedge clk_in or posedge reset) begin
        if (reset)
            divider <= {exp{1'b0}};
        else
            divider <= divider + 1'b1;
    end
endmodule
