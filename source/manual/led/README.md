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

## VHDL

``` vhdl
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

``` vhdl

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

``` vhdl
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

## Verilog

``` Verilog

```

``` Verilog

```

``` Verilog

```
