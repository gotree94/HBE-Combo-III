# VGA

## PIN MAP

```
set_location_assignment PIN_A22 -to green[6]
set_location_assignment PIN_E3 -to ~ASDO~
set_location_assignment PIN_B19 -to blue[3]
set_location_assignment PIN_A19 -to red[1]
set_location_assignment PIN_J25 -to m2
set_location_assignment PIN_A14 -to red[6]
set_location_assignment PIN_C15 -to vsync
set_location_assignment PIN_A23 -to green[3]
set_location_assignment PIN_G17 -to blue[0]
set_location_assignment PIN_AE24 -to ~LVDS150p/nCEO~
set_location_assignment PIN_K19 -to blue[5]
set_location_assignment PIN_A17 -to red[3]
set_location_assignment PIN_C16 -to syncn
set_location_assignment PIN_G13 -to green[0]
set_location_assignment PIN_G18 -to green[5]
set_location_assignment PIN_B20 -to blue[2]
set_location_assignment PIN_J24 -to synct
set_location_assignment PIN_F18 -to green[1]
set_location_assignment PIN_A20 -to red[0]
set_location_assignment PIN_B17 -to blue[7]
set_location_assignment PIN_J26 -to m1
set_location_assignment PIN_G14 -to red[5]
set_location_assignment PIN_F23 -to vclk
set_location_assignment PIN_B14 -to green[2]
set_location_assignment PIN_A21 -to green[7]
set_location_assignment PIN_D3 -to ~nCSO~
set_location_assignment PIN_J22 -to blue[4]
set_location_assignment PIN_A18 -to red[2]
set_location_assignment PIN_B16 -to blankn
set_location_assignment PIN_B15 -to red[7]
set_location_assignment PIN_J23 -to hsync
set_location_assignment PIN_F17 -to green[4]
set_location_assignment PIN_G16 -to blue[1]
set_location_assignment PIN_B18 -to blue[6]
set_location_assignment PIN_V4 -to reset
set_location_assignment PIN_G15 -to red[4]
```
---

## VDHL

### 640 * 480

* 표준 VGA(640×480@60)와 거의 같지만 total 카운트가 조금 다릅니다.

* 해상도 / 클럭
   * 활성 해상도: 640 × 480
   * 픽셀 클럭: 약 25.175 MHz (표준 VGA)
   * 리프레시: 약 60 Hz (25,175,000 / (795×526) ≈ 60.2 Hz)
   * 수평 타이밍 (c_h = 0..794, 총 795 픽셀)

```vhdl
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;

entity vga_data is
	port(
		line		: in std_logic_vector(9 downto 0);
		colume		: in std_logic_vector(9 downto 0);
		
		rgb_data	: out std_logic_vector(23 downto 0)
	);
end vga_data;

architecture data of vga_data is
begin

process(line, colume)
begin

	if line < 160 then
		rgb_data(23 downto 16)	<= not colume(8 downto 1);
		rgb_data(15 downto 8) 	<= (others => '0');
		rgb_data(7 downto 0) 	<= (others => '0');
	elsif line < 320 then
		rgb_data(23 downto 16) 	<= (others => '0');
		rgb_data(15 downto 8) 	<= colume(8 downto 1);
		rgb_data(7 downto 0) 	<= (others => '0');
	elsif line < 480 then
		rgb_data(23 downto 16) 	<= (others => '0');
		rgb_data(15 downto 8) 	<= (others => '0');
		rgb_data(7 downto 0) 	<= not colume(8 downto 1);
	end if;

end process;


end data;
```

```vhdl

-------------------------------------------------------------------------------
-- Title      : interface VGA
-- Project    : 
-------------------------------------------------------------------------------
-- File       : interface_vga.vhd
-- Author     :   <nouel@SARE>
-- Company    : 
-- Last update: 2003/10/01
-- Platform   : 
-------------------------------------------------------------------------------
-- Description: Utilise le mat뎣iel lancelot
--            : http://wwww.fpga.nl
-------------------------------------------------------------------------------
-- Revisions  :
-- Date        Version  Author  Description
-- 2003/09/17  1.0      nouel	Created
-------------------------------------------------------------------------------



LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;

ENTITY interface_vga IS
  PORT(
    reset      	: IN  std_ulogic;         -- reset de l'interface
    clk		   	: IN  std_ulogic;         -- horloge pixel
    rgb        	: IN  std_logic_vector(23 DOWNTO 0);  -- 3 couleurs 
    red	     	: OUT std_logic_vector(7 DOWNTO 0);  -- entree 1er dac
    green	    : OUT std_logic_vector(7 DOWNTO 0);  -- entree 2eme dac
    blue	    : OUT std_logic_vector(7 DOWNTO 0);  -- entree 3eme dac
    line_pix   : OUT std_logic_vector(9 DOWNTO 0);  -- compteur lignes pixels
    colum_pix : OUT std_logic_vector(9 DOWNTO 0);  -- compteur colonnes pixels
    m1, m2      : OUT std_ulogic;         -- mode select dac
    blank_n     : OUT std_ulogic;          -- commande DAC
    sync_n      : OUT std_ulogic;         -- commande DAC
    sync_t      : OUT std_ulogic;         -- commande DAC
    video_clk   : OUT std_ulogic;         -- commande DAC
    vga_vs      : OUT std_ulogic;         -- sur connecteur VGA
    vga_hs      : OUT std_ulogic         -- sur connecteur VGA
    );
END interface_vga;


ARCHITECTURE hb OF interface_vga IS
  SIGNAL video_on_v, video_on_h : std_ulogic;
BEGIN  -- pour_lancelot
  -- signaux fixes
  m1 <= '0';
  m2 <= '0';
  sync_n <= '1';
  sync_t <= '0';
  video_clk <= clk;

  -- transmission immediate
  red <= rgb(23 DOWNTO 16);
  green <= rgb(15 DOWNTO 8);
  blue <= rgb(7 DOWNTO 0);
  
  timing: PROCESS
    VARIABLE c_v, c_h : natural RANGE 0 TO 1023;
    -- en horizontal, on doit compter de 0  
  BEGIN  -- PROCESS timing
    WAIT UNTIL rising_edge(clk);
    IF reset = '1'  THEN
      c_v := 0;
      c_h := 0;
    ELSE
      -- en horizontal, on doit compter 794 lignes
      IF c_h = 794 THEN
        c_h := 0;
        -- en vertical , on doit compter 525 lignes
        IF c_v = 525 THEN
          c_v := 0;
        ELSE
          c_v := c_v + 1;    
        END IF;
      ELSE
        c_h := c_h + 1;
      END IF;
      -- synchro horizontale
      IF c_h < 751 AND c_h >= 655 THEN
        vga_hs <= '0';
      ELSE
        vga_hs <= '1';                   
      END IF;
      -- synchro verticale
      IF c_v = 490 OR c_v = 489 THEN
        vga_vs <= '0';
      ELSE
        vga_vs <= '1';
      END IF;
      -- signal de blank
      IF c_h < 640 THEN
        video_on_h <= '1';
        colum_pix <= std_logic_vector(to_unsigned(c_h,10));
      ELSE
        video_on_h <= '0';
      END IF;
      IF c_v <  480 THEN
        video_on_v <= '1';
        line_pix <= std_logic_vector(to_unsigned(c_v, 10));
      ELSE
        video_on_v <= '0'; 
      END IF;
    END IF;
  END PROCESS timing;

  blank_n <= video_on_h AND video_on_v;
END hb;

```

```vhdl
library ieee;
use ieee.std_logic_1164.all;

entity vga_test is
port(
	clk		: in std_logic;
	reset	: in std_logic;
	
	red		: out std_logic_vector(7 downto 0);
	green	: out std_logic_vector(7 downto 0);
	blue	: out std_logic_vector(7 downto 0);
	line	: out std_logic_vector(9 downto 0);
	colum	: out std_logic_vector(9 downto 0);
	m1		: out std_logic;
	m2		: out std_logic;
	blankn	: out std_logic;
	syncn	: out std_logic;
	synct	: out std_logic;
	vclk	: out std_logic;
	vsync	: out std_logic;
	hsync	: out std_logic);
end vga_test;

architecture hb of vga_test is

component vga_data
port(
	line	: in std_logic_vector(9 downto 0);
	colume	: in std_logic_vector(9 downto 0);
	
	rgb_data: out std_logic_vector(23 downto 0));
end component;

component interface_vga
port(
	reset	: in std_logic;
	clk		: in std_logic;
	rgb		: in std_logic_vector(23 downto 0);
	
	red		: out std_logic_vector(7 downto 0);
	green	: out std_logic_vector(7 downto 0);
	blue	: out std_logic_vector(7 downto 0);
	line_pix  : out std_logic_vector(9 downto 0);
	colum_pix : out std_logic_vector(9 downto 0);
	m1		: out std_logic;
	m2		: out std_logic;
	blank_n	: out std_logic;
	sync_n	: out std_logic;
	sync_t	: out std_logic;
	video_clk : out std_logic;
	vga_vs	: out std_logic;
	vga_hs	: out std_logic);
end component;

signal line_data	: std_logic_vector(9 downto 0);
signal colum_data	: std_logic_vector(9 downto 0);
signal line_d		: std_logic_vector(9 downto 0);
signal colum_d		: std_logic_vector(9 downto 0);
signal rgb_data		: std_logic_vector(23 downto 0);

begin

line_data <= line_d;
line <= line_d;
colum_data <= colum_d;
colum <= colum_d;

data_con	: vga_data
port map(
	line => line_data,
	colume => colum_data,
	rgb_data => rgb_data);

interface : interface_vga
port map(
	reset => reset,
	clk => clk,
	rgb => rgb_data,
	red => red,
	green => green,
	blue => blue,
	line_pix => line_d,
	colum_pix => colum_d,
	m1 => m1,
	m2 => m2,
	blank_n => blankn,
	sync_n => syncn,
	sync_t => synct,
	video_clk => vclk,
	vga_vs => vsync,
	vga_hs => hsync);
	
end hb;
```

---

### 1920×1080@60Hz

* 1920×1080@60Hz(CEA-861, 픽셀클럭 148.5MHz, H total 2200 / V total 1125, 양극성 동기)
* 50MHz만으로는 1920×1080@60Hz 출력이 불가능합니다. 
* 최소 픽셀 클럭이 약 148.5MHz 필요하므로, 50MHz를 PLL로 3배인 150MHz로 올려 사용하는 코드입니다.
* 1920*1060은 오타로 보고 1920×1080 기준으로 작성했습니다.

```vhdl
-------------------------------------------------------------------------------
-- Title      : interface VGA (1920x1080@60Hz)
-- Description: CEA-861 1080p60 timing, pixel clock 148.5 MHz
--   H: active 1920, front porch 88, sync 44, back porch 148, total 2200
--   V: active 1080, front porch  4, sync  5, back porch  36, total 1125
--   HSync / VSync: positive polarity
-------------------------------------------------------------------------------

LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;

ENTITY interface_vga IS
  PORT(
    reset      	: IN  std_ulogic;         -- reset de l'interface
    clk		   	: IN  std_ulogic;         -- horloge pixel (148.5 MHz)
    rgb        	: IN  std_logic_vector(23 DOWNTO 0);  -- 3 couleurs
    red	     	: OUT std_logic_vector(7 DOWNTO 0);  -- entree 1er dac
    green	    : OUT std_logic_vector(7 DOWNTO 0);  -- entree 2eme dac
    blue	    : OUT std_logic_vector(7 DOWNTO 0);  -- entree 3eme dac
    line_pix   	: OUT std_logic_vector(10 DOWNTO 0);  -- compteur lignes pixels
    colum_pix  	: OUT std_logic_vector(10 DOWNTO 0);  -- compteur colonnes pixels
    m1, m2      : OUT std_ulogic;         -- mode select dac
    blank_n     : OUT std_ulogic;          -- commande DAC
    sync_n      : OUT std_ulogic;         -- commande DAC
    sync_t      : OUT std_ulogic;         -- commande DAC
    video_clk   : OUT std_ulogic;         -- commande DAC
    vga_vs      : OUT std_ulogic;         -- sur connecteur VGA
    vga_hs      : OUT std_ulogic          -- sur connecteur VGA
    );
END interface_vga;


ARCHITECTURE hb OF interface_vga IS
  SIGNAL video_on_v, video_on_h : std_ulogic;
BEGIN
  -- signaux fixes
  m1 <= '0';
  m2 <= '0';
  sync_n <= '1';
  sync_t <= '0';
  video_clk <= clk;

  -- transmission immediate
  red <= rgb(23 DOWNTO 16);
  green <= rgb(15 DOWNTO 8);
  blue <= rgb(7 DOWNTO 0);

  timing: PROCESS
    VARIABLE c_v : natural RANGE 0 TO 1124;   -- 0 .. 1124 (total 1125)
    VARIABLE c_h : natural RANGE 0 TO 2199;   -- 0 .. 2199 (total 2200)
  BEGIN
    WAIT UNTIL rising_edge(clk);
    IF reset = '1' THEN
      c_v := 0;
      c_h := 0;
    ELSE
      -- horizontal: count 0 to 2199, then advance vertical
      IF c_h = 2199 THEN
        c_h := 0;
        -- vertical: count 0 to 1124
        IF c_v = 1124 THEN
          c_v := 0;
        ELSE
          c_v := c_v + 1;
        END IF;
      ELSE
        c_h := c_h + 1;
      END IF;

      -- synchro horizontale (positive) : 2008 .. 2051
      IF c_h >= 2008 AND c_h <= 2051 THEN
        vga_hs <= '1';
      ELSE
        vga_hs <= '0';
      END IF;

      -- synchro verticale (positive) : 1084 .. 1088
      IF c_v >= 1084 AND c_v <= 1088 THEN
        vga_vs <= '1';
      ELSE
        vga_vs <= '0';
      END IF;

      -- signal de blank / zone active
      IF c_h < 1920 THEN
        video_on_h <= '1';
        colum_pix <= std_logic_vector(to_unsigned(c_h, 11));
      ELSE
        video_on_h <= '0';
      END IF;

      IF c_v < 1080 THEN
        video_on_v <= '1';
        line_pix <= std_logic_vector(to_unsigned(c_v, 11));
      ELSE
        video_on_v <= '0';
      END IF;
    END IF;
  END PROCESS timing;

  blank_n <= video_on_h AND video_on_v;
END hb;

```

```vhdl
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;

-- Test pattern scaled for 1920x1080:
--   vertical thirds : 0..359 red, 360..719 green, 720..1079 blue
--   horizontal gradient uses colume(10 downto 3) across the full 1920 pixels
entity vga_data is
	port(
		line		: in std_logic_vector(10 downto 0);
		colume		: in std_logic_vector(10 downto 0);

		rgb_data	: out std_logic_vector(23 downto 0)
	);
end vga_data;

architecture data of vga_data is
begin

process(line, colume)
begin
	rgb_data <= (others => '0');

	if line < 360 then
		rgb_data(23 downto 16)	<= not colume(10 downto 3);
		rgb_data(15 downto 8) 	<= (others => '0');
		rgb_data(7 downto 0) 	<= (others => '0');
	elsif line < 720 then
		rgb_data(23 downto 16) 	<= (others => '0');
		rgb_data(15 downto 8) 	<= colume(10 downto 3);
		rgb_data(7 downto 0) 	<= (others => '0');
	elsif line < 1080 then
		rgb_data(23 downto 16) 	<= (others => '0');
		rgb_data(15 downto 8) 	<= (others => '0');
		rgb_data(7 downto 0) 	<= not colume(10 downto 3);
	end if;
end process;

end data;

```

```vhdl
library ieee;
use ieee.std_logic_1164.all;

-- Top level, retimed for 1920x1080@60Hz (11-bit pixel counters)
entity vga_test is
port(
	clk		: in std_logic;
	reset	: in std_logic;

	red		: out std_logic_vector(7 downto 0);
	green	: out std_logic_vector(7 downto 0);
	blue	: out std_logic_vector(7 downto 0);
	line	: out std_logic_vector(10 downto 0);
	colum	: out std_logic_vector(10 downto 0);
	m1		: out std_logic;
	m2		: out std_logic;
	blankn	: out std_logic;
	syncn	: out std_logic;
	synct	: out std_logic;
	vclk	: out std_logic;
	vsync	: out std_logic;
	hsync	: out std_logic);
end vga_test;

architecture hb of vga_test is

component vga_data
port(
	line	: in std_logic_vector(10 downto 0);
	colume	: in std_logic_vector(10 downto 0);

	rgb_data: out std_logic_vector(23 downto 0));
end component;

component interface_vga
port(
	reset	: in std_logic;
	clk		: in std_logic;
	rgb		: in std_logic_vector(23 downto 0);

	red		: out std_logic_vector(7 downto 0);
	green	: out std_logic_vector(7 downto 0);
	blue	: out std_logic_vector(7 downto 0);
	line_pix  : out std_logic_vector(10 downto 0);
	colum_pix : out std_logic_vector(10 downto 0);
	m1		: out std_logic;
	m2		: out std_logic;
	blank_n	: out std_logic;
	sync_n	: out std_logic;
	sync_t	: out std_logic;
	video_clk : out std_logic;
	vga_vs	: out std_logic;
	vga_hs	: out std_logic);
end component;

signal line_data	: std_logic_vector(10 downto 0);
signal colum_data	: std_logic_vector(10 downto 0);
signal line_d		: std_logic_vector(10 downto 0);
signal colum_d		: std_logic_vector(10 downto 0);
signal rgb_data		: std_logic_vector(23 downto 0);

begin

line_data <= line_d;
line <= line_d;
colum_data <= colum_d;
colum <= colum_d;

data_con	: vga_data
port map(
	line => line_data,
	colume => colum_data,
	rgb_data => rgb_data);

interface : interface_vga
port map(
	reset => reset,
	clk => clk,
	rgb => rgb_data,
	red => red,
	green => green,
	blue => blue,
	line_pix => line_d,
	colum_pix => colum_d,
	m1 => m1,
	m2 => m2,
	blank_n => blankn,
	sync_n => syncn,
	sync_t => synct,
	video_clk => vclk,
	vga_vs => vsync,
	vga_hs => hsync);

end hb;
```


---

## Verilog

### 1920×1080@60Hz

* 1920×1080@60Hz(CEA-861, 픽셀클럭 148.5MHz, H total 2200 / V total 1125, 양극성 동기)
* 50MHz만으로는 1920×1080@60Hz 출력이 불가능합니다. 
* 최소 픽셀 클럭이 약 148.5MHz 필요하므로, 50MHz를 PLL로 3배인 150MHz로 올려 사용하는 코드입니다.
* 1920*1060은 오타로 보고 1920×1080 기준으로 작성했습니다.

```verilog
module vga_test (
    input  wire        clk,
    input  wire        reset,
    output wire [7:0]  red,
    output wire [7:0]  green,
    output wire [7:0]  blue,
    output wire [11:0] line,
    output wire [11:0] colum,
    output wire        m1,
    output wire        m2,
    output wire        blankn,
    output wire        syncn,
    output wire        synct,
    output wire        vclk,
    output wire        vsync,
    output wire        hsync
);

wire        clk_pix;
wire [11:0] line_d;
wire [11:0] colum_d;
wire [23:0] rgb_data;

pll_150m u_pll (
    .inclk0(clk),
    .c0(clk_pix)
);

assign line  = line_d;
assign colum = colum_d;

vga_data data_con (
    .line      (line_d),
    .colume    (colum_d),
    .rgb_data  (rgb_data)
);

interface_vga u_interface (
    .reset      (reset),
    .clk        (clk_pix),
    .rgb        (rgb_data),
    .red        (red),
    .green      (green),
    .blue       (blue),
    .line_pix   (line_d),
    .colum_pix  (colum_d),
    .m1         (m1),
    .m2         (m2),
    .blank_n    (blankn),
    .sync_n     (syncn),
    .sync_t     (synct),
    .video_clk  (vclk),
    .vga_vs     (vsync),
    .vga_hs     (hsync)
);

endmodule


module vga_data (
    input  wire [11:0] line,
    input  wire [11:0] colume,
    output reg  [23:0] rgb_data
);

localparam [11:0] H_ACTIVE   = 12'd1920;
localparam [11:0] V_ACTIVE   = 12'd1080;
localparam [11:0] V_THIRD    = V_ACTIVE / 3;
localparam [11:0] V_TWO_THIRD = V_THIRD * 2;

always @(*) begin
    rgb_data = 24'h000000;

    if ((line < V_ACTIVE) && (colume < H_ACTIVE)) begin
        if (line < V_THIRD) begin
            rgb_data[23:16] = ~colume[10:3];
            rgb_data[15:8]  = 8'h00;
            rgb_data[7:0]   = 8'h00;
        end
        else if (line < V_TWO_THIRD) begin
            rgb_data[23:16] = 8'h00;
            rgb_data[15:8]  = colume[10:3];
            rgb_data[7:0]   = 8'h00;
        end
        else begin
            rgb_data[23:16] = 8'h00;
            rgb_data[15:8]  = 8'h00;
            rgb_data[7:0]   = ~colume[10:3];
        end
    end
end

endmodule


module interface_vga (
    input  wire        reset,
    input  wire        clk,
    input  wire [23:0] rgb,
    output wire [7:0]  red,
    output wire [7:0]  green,
    output wire [7:0]  blue,
    output wire [11:0] line_pix,
    output wire [11:0] colum_pix,
    output wire        m1,
    output wire        m2,
    output wire        blank_n,
    output wire        sync_n,
    output wire        sync_t,
    output wire        video_clk,
    output wire        vga_vs,
    output wire        vga_hs
);

localparam [11:0] H_ACTIVE = 12'd1920;
localparam [11:0] H_FRONT  = 12'd88;
localparam [11:0] H_SYNC   = 12'd44;
localparam [11:0] H_BACK   = 12'd148;
localparam [11:0] H_TOTAL  = H_ACTIVE + H_FRONT + H_SYNC + H_BACK;

localparam [11:0] V_ACTIVE = 12'd1080;
localparam [11:0] V_FRONT  = 12'd4;
localparam [11:0] V_SYNC   = 12'd5;
localparam [11:0] V_TOTAL  = 12'd1136;

localparam HSYNC_ACTIVE = 1'b1;
localparam VSYNC_ACTIVE = 1'b1;

reg [11:0] h_cnt;
reg [11:0] v_cnt;

wire video_on_h;
wire video_on_v;
wire h_sync_now;
wire v_sync_now;

assign video_on_h = (h_cnt < H_ACTIVE);
assign video_on_v = (v_cnt < V_ACTIVE);

assign h_sync_now =
    (h_cnt >= (H_ACTIVE + H_FRONT)) &&
    (h_cnt <  (H_ACTIVE + H_FRONT + H_SYNC));

assign v_sync_now =
    (v_cnt >= (V_ACTIVE + V_FRONT)) &&
    (v_cnt <  (V_ACTIVE + V_FRONT + V_SYNC));

always @(posedge clk) begin
    if (reset) begin
        h_cnt <= 12'd0;
        v_cnt <= 12'd0;
    end
    else if (h_cnt == (H_TOTAL - 12'd1)) begin
        h_cnt <= 12'd0;

        if (v_cnt == (V_TOTAL - 12'd1))
            v_cnt <= 12'd0;
        else
            v_cnt <= v_cnt + 12'd1;
    end
    else begin
        h_cnt <= h_cnt + 12'd1;
    end
end

assign red   = rgb[23:16];
assign green = rgb[15:8];
assign blue  = rgb[7:0];

assign m1        = 1'b0;
assign m2        = 1'b0;
assign sync_n    = 1'b1;
assign sync_t    = 1'b0;
assign video_clk = clk;

assign line_pix  = v_cnt;
assign colum_pix = h_cnt;

assign blank_n = video_on_h && video_on_v;

assign vga_hs = h_sync_now ? HSYNC_ACTIVE : ~HSYNC_ACTIVE;
assign vga_vs = v_sync_now ? VSYNC_ACTIVE : ~VSYNC_ACTIVE;

endmodule
```

* pll_150m은 Quartus PLL / Vivado Clocking Wizard 등으로 50MHz → 150MHz 생성 후 포트명을 inclk0, c0에 맞춰주세요.
* 카운터가 1920/1080을 표현해야 하므로 line, colum 폭을 10비트에서 12비트로 변경했습니다.
* 타이밍은 2200 × 1136 @ 150MHz로 약 60.02Hz입니다.
* 1080p 표준 싱크 극성은 보통 positive라서 HSYNC_ACTIVE = 1, VSYNC_ACTIVE = 1로 두었습니다. 기존처럼 active-low가 필요하면 둘 다 1'b0으로 바꾸세요.
* 실제로 1920×1060이 맞다면 vga_data와 interface_vga의 V_ACTIVE를 12'd1060으로 바꾸면 됩니다.


### 자동차 게임

```verilog
module vga_test (
    input  wire        clk,
    input  wire        reset,
    input  wire        btn_left,
    input  wire        btn_right,
    output wire [7:0]  red,
    output wire [7:0]  green,
    output wire [7:0]  blue,
    output wire [11:0] line,
    output wire [11:0] colum,
    output wire        m1,
    output wire        m2,
    output wire        blankn,
    output wire        syncn,
    output wire        synct,
    output wire        vclk,
    output wire        vsync,
    output wire        hsync
);

wire        clk_pix;
wire [11:0] line_d;
wire [11:0] colum_d;
wire [23:0] rgb_data;

pll_150m u_pll (
    .inclk0(clk),
    .c0(clk_pix)
);

assign line  = line_d;
assign colum = colum_d;

vga_game game_con (
    .clk       (clk_pix),
    .reset     (reset),
    .btn_left  (btn_left),
    .btn_right (btn_right),
    .line      (line_d),
    .colume    (colum_d),
    .rgb_data  (rgb_data)
);

interface_vga u_interface (
    .reset      (reset),
    .clk        (clk_pix),
    .rgb        (rgb_data),
    .red        (red),
    .green      (green),
    .blue       (blue),
    .line_pix   (line_d),
    .colum_pix  (colum_d),
    .m1         (m1),
    .m2         (m2),
    .blank_n    (blankn),
    .sync_n     (syncn),
    .sync_t     (synct),
    .video_clk  (vclk),
    .vga_vs     (vsync),
    .vga_hs     (hsync)
);

endmodule


module vga_game (
    input  wire        clk,
    input  wire        reset,
    input  wire        btn_left,
    input  wire        btn_right,
    input  wire [11:0] line,
    input  wire [11:0] colume,
    output reg  [23:0] rgb_data
);

localparam [11:0] H_ACTIVE = 12'd1920;
localparam [11:0] V_ACTIVE = 12'd1080;

localparam [11:0] ROAD_L = 12'd480;
localparam [11:0] ROAD_R = 12'd1440;

localparam [11:0] CAR_W = 12'd160;
localparam [11:0] CAR_H = 12'd220;
localparam [11:0] CAR_Y = 12'd800;
localparam [11:0] CAR_MIN_X = ROAD_L + 12'd20;
localparam [11:0] CAR_MAX_X = ROAD_R - CAR_W - 12'd20;
localparam [11:0] CAR_STEP = 12'd8;

localparam [6:0] SCROLL_STEP = 7'd8;

reg [11:0] car_x;
reg [6:0]  scroll_y;

reg btn_left_s1;
reg btn_left_s2;
reg btn_right_s1;
reg btn_right_s2;

wire frame_start;
wire [6:0] dash_phase;
wire dash_on;

assign frame_start = (line == 12'd0) && (colume == 12'd0);
assign dash_phase = line[6:0] - scroll_y;
assign dash_on = (dash_phase < 7'd64);

always @(posedge clk) begin
    if (reset) begin
        btn_left_s1  <= 1'b0;
        btn_left_s2  <= 1'b0;
        btn_right_s1 <= 1'b0;
        btn_right_s2 <= 1'b0;
    end
    else begin
        btn_left_s1  <= btn_left;
        btn_left_s2  <= btn_left_s1;
        btn_right_s1 <= btn_right;
        btn_right_s2 <= btn_right_s1;
    end
end

always @(posedge clk) begin
    if (reset) begin
        car_x    <= 12'd880;
        scroll_y <= 7'd0;
    end
    else if (frame_start) begin
        scroll_y <= scroll_y + SCROLL_STEP;

        if (btn_left_s2 && !btn_right_s2) begin
            if (car_x <= (CAR_MIN_X + CAR_STEP))
                car_x <= CAR_MIN_X;
            else
                car_x <= car_x - CAR_STEP;
        end
        else if (btn_right_s2 && !btn_left_s2) begin
            if (car_x >= (CAR_MAX_X - CAR_STEP))
                car_x <= CAR_MAX_X;
            else
                car_x <= car_x + CAR_STEP;
        end
    end
end

always @(*) begin
    rgb_data = 24'h000000;

    if ((line < V_ACTIVE) && (colume < H_ACTIVE)) begin

        if ((colume < ROAD_L) || (colume >= ROAD_R)) begin
            rgb_data = 24'h008000;
        end
        else begin
            rgb_data = 24'h303030;

            if (((colume >= ROAD_L) && (colume < (ROAD_L + 12'd20))) ||
                ((colume >= (ROAD_R - 12'd20)) && (colume < ROAD_R))) begin
                rgb_data = 24'hFFFFFF;
            end

            if ((colume >= 12'd940) && (colume < 12'd980) && dash_on) begin
                rgb_data = 24'hFFFF00;
            end
        end

        if ((colume >= car_x) && (colume < (car_x + CAR_W)) &&
            (line >= CAR_Y) && (line < (CAR_Y + CAR_H))) begin

            rgb_data = 24'hC00000;

            if ((colume >= (car_x + 12'd20)) &&
                (colume < (car_x + CAR_W - 12'd20)) &&
                (line >= (CAR_Y + 12'd20)) &&
                (line < (CAR_Y + 12'd75))) begin
                rgb_data = 24'h00C0FF;
            end

            if ((colume >= (car_x + 12'd20)) &&
                (colume < (car_x + CAR_W - 12'd20)) &&
                (line >= (CAR_Y + 12'd145)) &&
                (line < (CAR_Y + 12'd195))) begin
                rgb_data = 24'h004060;
            end

            if (((colume < (car_x + 12'd15)) ||
                 (colume >= (car_x + CAR_W - 12'd15))) &&
                (((line >= (CAR_Y + 12'd25)) &&
                  (line < (CAR_Y + 12'd65))) ||
                 ((line >= (CAR_Y + 12'd155)) &&
                  (line < (CAR_Y + 12'd195))))) begin
                rgb_data = 24'h101010;
            end
        end
    end
end

endmodule
```

```verilog
module interface_vga (
    input  wire        reset,
    input  wire        clk,
    input  wire [23:0] rgb,
    output wire [7:0]  red,
    output wire [7:0]  green,
    output wire [7:0]  blue,
    output wire [11:0] line_pix,
    output wire [11:0] colum_pix,
    output wire        m1,
    output wire        m2,
    output wire        blank_n,
    output wire        sync_n,
    output wire        sync_t,
    output wire        video_clk,
    output wire        vga_vs,
    output wire        vga_hs
);

localparam [11:0] H_ACTIVE = 12'd1920;
localparam [11:0] H_FRONT  = 12'd88;
localparam [11:0] H_SYNC   = 12'd44;
localparam [11:0] H_BACK   = 12'd148;
localparam [11:0] H_TOTAL  = H_ACTIVE + H_FRONT + H_SYNC + H_BACK;

localparam [11:0] V_ACTIVE = 12'd1080;
localparam [11:0] V_FRONT  = 12'd4;
localparam [11:0] V_SYNC   = 12'd5;
localparam [11:0] V_TOTAL  = 12'd1136;

localparam HSYNC_ACTIVE = 1'b1;
localparam VSYNC_ACTIVE = 1'b1;

reg [11:0] h_cnt;
reg [11:0] v_cnt;

wire video_on_h;
wire video_on_v;
wire h_sync_now;
wire v_sync_now;

assign video_on_h = (h_cnt < H_ACTIVE);
assign video_on_v = (v_cnt < V_ACTIVE);

assign h_sync_now =
    (h_cnt >= (H_ACTIVE + H_FRONT)) &&
    (h_cnt <  (H_ACTIVE + H_FRONT + H_SYNC));

assign v_sync_now =
    (v_cnt >= (V_ACTIVE + V_FRONT)) &&
    (v_cnt <  (V_ACTIVE + V_FRONT + V_SYNC));

always @(posedge clk) begin
    if (reset) begin
        h_cnt <= 12'd0;
        v_cnt <= 12'd0;
    end
    else if (h_cnt == (H_TOTAL - 12'd1)) begin
        h_cnt <= 12'd0;

        if (v_cnt == (V_TOTAL - 12'd1))
            v_cnt <= 12'd0;
        else
            v_cnt <= v_cnt + 12'd1;
    end
    else begin
        h_cnt <= h_cnt + 12'd1;
    end
end

assign red   = rgb[23:16];
assign green = rgb[15:8];
assign blue  = rgb[7:0];

assign m1        = 1'b0;
assign m2        = 1'b0;
assign sync_n    = 1'b1;
assign sync_t    = 1'b0;
assign video_clk = clk;

assign line_pix  = v_cnt;
assign colum_pix = h_cnt;

assign blank_n = video_on_h && video_on_v;

assign vga_hs = h_sync_now ? HSYNC_ACTIVE : ~HSYNC_ACTIVE;
assign vga_vs = v_sync_now ? VSYNC_ACTIVE : ~VSYNC_ACTIVE;

endmodule
```
