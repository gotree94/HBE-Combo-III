// interface_vga.v
// Verilog conversion of interface_vga.vhd, retimed for 1920x1080@60Hz
// CEA-861 1080p60: pixel clock 148.5 MHz
//   H: active 1920, front porch 88, sync 44, back porch 148, total 2200
//   V: active 1080, front porch  4, sync  5, back porch  36, total 1125
//   HSync/VSync both positive polarity
module interface_vga (
	input  wire       reset,
	input  wire       clk,
	input  wire [23:0] rgb,
	output wire [7:0]  red,
	output wire [7:0]  green,
	output wire [7:0]  blue,
	output reg  [10:0] line_pix,
	output reg  [10:0] colum_pix,
	output wire        m1,
	output wire        m2,
	output wire        blank_n,
	output wire        sync_n,
	output wire        sync_t,
	output wire        video_clk,
	output reg         vga_vs,
	output reg         vga_hs
);

	reg video_on_v, video_on_h;
	reg [11:0] c_h;   // 0..2199
	reg [10:0] c_v;   // 0..1124

	// fixed signals
	assign m1        = 1'b0;
	assign m2        = 1'b0;
	assign sync_n    = 1'b1;
	assign sync_t    = 1'b0;
	assign video_clk = clk;

	// immediate transmission
	assign red   = rgb[23:16];
	assign green = rgb[15:8];
	assign blue  = rgb[7:0];

	always @(posedge clk) begin
		if (reset) begin
			c_v <= 11'd0;
			c_h <= 12'd0;
		end
		else begin
			// horizontal: count 0 to 2199
			if (c_h == 12'd2199) begin
				c_h <= 12'd0;
				// vertical: count 0 to 1124
				if (c_v == 11'd1124)
					c_v <= 11'd0;
				else
					c_v <= c_v + 11'd1;
			end
			else begin
				c_h <= c_h + 12'd1;
			end

			// horizontal sync (positive): 2008 .. 2051
			if ((c_h >= 12'd2008) && (c_h <= 12'd2051))
				vga_hs <= 1'b1;
			else
				vga_hs <= 1'b0;

			// vertical sync (positive): 1084 .. 1088
			if ((c_v >= 11'd1084) && (c_v <= 11'd1088))
				vga_vs <= 1'b1;
			else
				vga_vs <= 1'b0;

			// blank / active pixel region
			if (c_h < 12'd1920) begin
				video_on_h <= 1'b1;
				colum_pix  <= c_h[10:0];
			end
			else begin
				video_on_h <= 1'b0;
			end

			if (c_v < 11'd1080) begin
				video_on_v <= 1'b1;
				line_pix   <= c_v;
			end
			else begin
				video_on_v <= 1'b0;
			end
		end
	end

	assign blank_n = video_on_h & video_on_v;

endmodule
