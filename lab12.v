module lab12 (clk, rst, day_night, light_led, led_com, seg7_out, seg7_sel, row_en);
input		clk;
input		rst;
input		day_night;
output[5:0]	light_led;//pin E2 ,D3 ,C2 ,N1 ,AA1 ,AA2
output	led_com;//pin N20
output[2:0]	seg7_sel;//pin AB10 ,AB11, AA12
output[6:0]	seg7_out;
output[1:0] row_en;
wire		led_com;
wire		clk_cnt_dn;
wire[7:0]	g1_cnt;
wire[7:0]	g2_cnt;
wire[7:0]   active_cnt;
wire[7:0]	count_out;
assign	led_com= 1'b1;
assign active_cnt = (g1_cnt != 8'h00) ? g1_cnt : 
                    (g2_cnt != 8'h00) ? g2_cnt : 8'h00;
assign	count_out = active_cnt;
assign led_com = 1'b1;
assign row_en = 2'b11;
freq_div#(23) M0(clk, rst, clk_cnt_dn);
freq_div#(21) M1(clk, rst, clk_fst);
freq_div#(15) M2(clk, rst, clk_sel);
traffic M3(clk_fst, clk_cnt_dn, rst, day_night, g1_cnt, g2_cnt, light_led);
bcd_to_seg7 M4( .bcd_in(key_code), .seg7(seg7));
seg7_select#(2) M5(.clk_sel(clk_sel), .rst(rst), .din(count_out), .seg7_sel(seg7_sel));
endmodule

module light_cnt_dn_29 (clk, rst, enable, cnt);
input		clk, rst, enable;
output	[7:0]	cnt;
reg[7:0]	cnt;//MSB[7:4] for 十位數,LSB[3:0] for 個位數
always@(posedge clk or posedge rst) begin
if(rst)
	cnt= 8'b0; // initial state
else if(enable)  // 0 -> 29 -> 24 -> ... -> 1 -> 0 -> 29
	if(cnt== 8'b0)
		 cnt <= 8'h29;  // 29
	else if(cnt[3:0] == 4'd0) begin  // 20 -> 19, 10 -> 09
		 cnt[3:0] <= 4'd9; 
		 cnt[7:4] <= cnt[7:4] - 4'd1; 	  
	end
	else
		 cnt[3:0] <= cnt[3:0] - 4'd1;  // 19 -> 18, 18 -> 17, 17 -> 16, …
else	cnt=8'b0;	
end
endmodule

module ryg_ctl (clk_fst, clk_cnt_dn, rst, day_night, g1_cnt, g2_cnt, g1_en, g2_en, light_led, row_en);
input	clk_fst, clk_cnt_dn, rst, day_night;
input[7:0]	g1_cnt, g2_cnt;
output reg g1_en, g2_en;
output reg [5:0] light_led;
output reg [1:0] row_en;
reg[2:0]	mode;
always@(posedge clk_fst or posedge rst) begin
if (rst)begin
	light_led <= 6'b001_100; // g1 : r2
	mode <= 3'b0;
	g1_en <= 1'b0;
	g2_en <= 1'b0;
   	end
else if(day_night == 1'b1) // day time
case(mode)
3'd0: begin
	light_led <= 6'b001_100; // g1 : r2
	g1_en <= 1'b1; 	// g1 count down
	if(g1_cnt == 8'h09) 	// after 20 seconds
	mode <= 3'd1; 
	end
3'd1: begin	// g1 flashes : r2
light_led <= {2'b00, clk_fst, 3'b100};
	if (g1_cnt == 8'b0000_0100) //after 5 seconds
	mode <= 3'd2; 
	else
	light_led[3] <= clk_cnt_dn;	// g1 flashes
	end
3'd2: begin
	light_led = 6'b010_100; 	 // y1 : r2
	if (g1_cnt == 8'b0000_0000) begin	// after 4 seconds
	g1_en <= 1'b0;
	mode <= 3'd3;	
	end
	end
3'd3: begin
	light_led <= 6'b100_001; 	// r1 : g2
	g2_en <= 1'b1;
	if(g2_cnt == 8'b0000_1001)	// after 20 seconds
	mode <= 3'd4; 
	end
3'd4: begin	// r1 : g2 flashes
light_led <= {3'b100, 2'b00, clk_fst};
	if(g2_cnt == 8'b0000_0100)	// after 5 seconds
	mode <= 3'd5; 
	else
	light_led[0] <= clk_cnt_dn;	// g2 flashes
	end
3'd5: begin	
	light_led <= 6'b100_010;	// r1 : y2
	if (g2_cnt == 8'b0000_0000) begin	// after 4 seconds
	g2_en <= 1'b0;
	mode <= 3'd0;
	end
	end
default: begin	// back to mode0
	light_led <= 6'b001_100; 	// g1 : r2
	g1_en <= 1'b1; // g1 count down
	if(g1_cnt == 8'b0000_1001) 	// after 20 seconds
	mode <= mode + 3'b1; 
	end
endcase
else if(day_night == 1'b0)begin  // night time
row_en <= 2'b11;
light_led <= {{1'b0, clk_cnt_dn, 1'b0}, {1'b0, clk_cnt_dn, 1'b0}}; 
// y1 flashes : y2 flashes
g1_en <= 1'b0;
g2_en <= 1'b0;
mode <= 3'd0;
light_led <= {1'b0, clk_fst, 1'b0, 1'b0, clk_fst, 1'b0};
end
end
endmodule

module traffic (clk_fst, clk_cnt_dn, rst, day_night, g1_cnt, g2_cnt, light_led);
input clk_fst, clk_cnt_dn, rst, day_night;
output[5:0]	light_led;
output[7:0]	g1_cnt;
output[7:0]	g2_cnt;
wire	g1_en, g2_en;
wire[7:0]	g1_cnt;
wire[7:0]	g2_cnt;
ryg_ctl M0(clk_fst, clk_cnt_dn, rst, day_night, g1_cnt, g2_cnt, g1_en, g2_en, light_led, row_en);
light_cnt_dn_29 M1(.clk(clk_cnt_dn), .rst(rst), .enable(g1_en), .cnt(g1_cnt)); // for light 1
light_cnt_dn_29 M2(.clk(clk_cnt_dn), .rst(rst), .enable(g2_en), .cnt(g2_cnt)); // for light 2 
endmodule


module seg7_select(clk_sel, rst, din, seg7_sel, seg7_out); // 加入 din 與 seg7_out
parameter	num_use= 2;
input		clk_sel, rst;
input [7:0] din;        // 接收 count_out (BCD十位+個位)
output[2:0]	seg7_sel;
output[6:0]	seg7_out;   // 輸出段碼

reg	[2:0]	seg7_sel;
reg [3:0]   bcd_in;     // 送入解碼器的 4 位元

// 選位邏輯
always@ (posedge clk_sel or posedge rst) begin
    if(rst) seg7_sel <= 3'b101; 
    else if(seg7_sel == 3'b101 - (num_use-1)) seg7_sel <= 3'b101;
    else seg7_sel <= seg7_sel - 3'b001;
end

// 資料選擇邏輯
always @(*) begin
    case(seg7_sel)
        3'b101:  bcd_in = din[3:0]; // 個位
        3'b100:  bcd_in = din[7:4]; // 十位
        default: bcd_in = 4'h0;
    endcase
end

// 內部呼叫轉碼器
bcd_to_seg7 M_DEC(.bcd_in(bcd_in), .seg7(seg7_out));

endmodule


module bcd_to_seg7(bcd_in, seg7);
input[3:0] bcd_in;
output reg [6:0] seg7;
always@ (*)begin
case(bcd_in) // abcdefg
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

module freq_div(clk_in, rst, clk_out);
parameter exp = 20;   
input clk_in, rst;
output clk_out;
reg[exp-1:0] divider;
integer i;
assign clk_out= divider[exp-1];
always@ (posedge clk_in or posedge rst) //正緣觸發
begin
if(rst)
for(i=0; i < exp; i=i+1)
divider[i] = 1'b0;
else
divider = divider+ 1'b1;
end
endmodule
