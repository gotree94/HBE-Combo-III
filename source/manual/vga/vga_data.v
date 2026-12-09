// vga_data.v
// Verilog conversion of vga_data.vhd, scaled for 1920x1080
// Vertical thirds: 0..359 red, 360..719 green, 720..1079 blue
// Horizontal gradient uses colume[10:3] across the full 1920 pixels
module vga_data (
	input  wire [10:0] line,
	input  wire [10:0] colume,
	output reg  [23:0] rgb_data
);

	always @(*) begin
		rgb_data = 24'h000000;
		if (line < 11'd360) begin
			rgb_data[23:16] = ~colume[10:3];
			rgb_data[15:8]  = 8'h00;
			rgb_data[7:0]   = 8'h00;
		end
		else if (line < 11'd720) begin
			rgb_data[23:16] = 8'h00;
			rgb_data[15:8]  = colume[10:3];
			rgb_data[7:0]   = 8'h00;
		end
		else if (line < 11'd1080) begin
			rgb_data[23:16] = 8'h00;
			rgb_data[15:8]  = 8'h00;
			rgb_data[7:0]   = ~colume[10:3];
		end
	end

endmodule
