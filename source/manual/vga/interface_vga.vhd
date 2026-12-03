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
