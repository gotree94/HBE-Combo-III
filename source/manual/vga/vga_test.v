// vga_test.v
// Verilog conversion of vga_test.vhd (top level), 1920x1080@60Hz
module vga_test (
	input  wire        clk,
	input  wire        reset,
	output wire [7:0]  red,
	output wire [7:0]  green,
	output wire [7:0]  blue,
	output wire [10:0] line,
	output wire [10:0] colum,
	output wire        m1,
	output wire        m2,
	output wire        blankn,
	output wire        syncn,
	output wire        synct,
	output wire        vclk,
	output wire        vsync,
	output wire        hsync
);

	wire [10:0] line_data;
	wire [10:0] colum_data;
	wire [10:0] line_d;
	wire [10:0] colum_d;
	wire [23:0] rgb_data;

	assign line_data  = line_d;
	assign line       = line_d;
	assign colum_data = colum_d;
	assign colum      = colum_d;

	vga_data data_con (
		.line     (line_data),
		.colume   (colum_data),
		.rgb_data (rgb_data)
	);

	interface_vga interface_inst (
		.reset     (reset),
		.clk       (clk),
		.rgb       (rgb_data),
		.red       (red),
		.green     (green),
		.blue      (blue),
		.line_pix  (line_d),
		.colum_pix (colum_d),
		.m1        (m1),
		.m2        (m2),
		.blank_n   (blankn),
		.sync_n    (syncn),
		.sync_t    (synct),
		.video_clk (vclk),
		.vga_vs    (vsync),
		.vga_hs    (hsync)
	);

endmodule
