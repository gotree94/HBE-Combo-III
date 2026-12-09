# Audio

## PIN MAP

```
set_location_assignment PIN_V3 -to sw_record
set_location_assignment PIN_V2 -to sw_play
set_location_assignment PIN_V4 -to sw_reset
set_location_assignment PIN_W4 -to sw_stop
set_location_assignment PIN_N2 -to clk

set_location_assignment PIN_F15 -to codec_sdin
set_location_assignment PIN_M22 -to codec_mode
set_location_assignment PIN_N23 -to codec_lrcout
set_location_assignment PIN_N24 -to codec_din
set_location_assignment PIN_F14 -to codec_sclk
set_location_assignment PIN_V21 -to codec_bclk
set_location_assignment PIN_F13 -to codec_dout
set_location_assignment PIN_M23 -to codec_csn
set_location_assignment PIN_F21 -to codec_mclk
set_location_assignment PIN_E20 -to codec_lrcin

set_location_assignment PIN_AE11 -to led_play

set_location_assignment PIN_J20 -to sram_we
set_location_assignment PIN_J21 -to sram_oe
set_location_assignment PIN_H26 -to sram_cs
set_location_assignment PIN_G23 -to sram_lb[0]
set_location_assignment PIN_G24 -to sram_lb[1]
set_location_assignment PIN_H23 -to sram_ub[0]
set_location_assignment PIN_H24 -to sram_ub[1]

set_location_assignment PIN_AE10 -to led_record

set_location_assignment PIN_B24 -to sram_add[0]
set_location_assignment PIN_B25 -to sram_add[1]
set_location_assignment PIN_C24 -to sram_add[2]
set_location_assignment PIN_C25 -to sram_add[3]
set_location_assignment PIN_D23 -to sram_add[4]
set_location_assignment PIN_D25 -to sram_add[5]
set_location_assignment PIN_D26 -to sram_add[6]
set_location_assignment PIN_E22 -to sram_add[7]
set_location_assignment PIN_E23 -to sram_add[8]
set_location_assignment PIN_E24 -to sram_add[9]
set_location_assignment PIN_E25 -to sram_add[10]
set_location_assignment PIN_E26 -to sram_add[11]
set_location_assignment PIN_F20 -to sram_add[12]
set_location_assignment PIN_F24 -to sram_add[13]
set_location_assignment PIN_F25 -to sram_add[14]
set_location_assignment PIN_F26 -to sram_add[15]
set_location_assignment PIN_G21 -to sram_add[16]
set_location_assignment PIN_G22 -to sram_add[17]

set_location_assignment PIN_P23 -to sram_data[0]
set_location_assignment PIN_P24 -to sram_data[1]
set_location_assignment PIN_R20 -to sram_data[2]
set_location_assignment PIN_R24 -to sram_data[3]
set_location_assignment PIN_R25 -to sram_data[4]
set_location_assignment PIN_T20 -to sram_data[5]
set_location_assignment PIN_T21 -to sram_data[6]
set_location_assignment PIN_T22 -to sram_data[7]
set_location_assignment PIN_T23 -to sram_data[8]
set_location_assignment PIN_T24 -to sram_data[9]
set_location_assignment PIN_T25 -to sram_data[10]
set_location_assignment PIN_U20 -to sram_data[11]
set_location_assignment PIN_U21 -to sram_data[12]
set_location_assignment PIN_U22 -to sram_data[13]
set_location_assignment PIN_U23 -to sram_data[14]
set_location_assignment PIN_U24 -to sram_data[15]
```


## VHDL

```vhdl
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;

entity audio_setup is
port (
	resetn :	in	std_logic;
	clk :	in	std_logic;

	-- 0:2wire, 1:SPI  
	codec_mode : out std_logic;
	-- control port serial data clock
	codec_sclk : out std_logic;
	-- control port input latch/address select
	codec_csn :	out std_logic;
	-- control port serial data input
	codec_sdin : out std_logic

);
end audio_setup;

architecture a of audio_setup is
   
constant	ad_left_lin_vol :	std_logic_vector (6 downto	0)	:=	"0000000";
constant	ad_right_lin_vol : std_logic_vector	(6	downto 0) := "0000001";
constant	ad_left_head_vol:	std_logic_vector (6 downto	0)	:=	"0000010";
constant	ad_right_head_vol	: std_logic_vector (6 downto 0) := "0000011";
constant	ad_analog_path	: std_logic_vector (6 downto 0) := "0000100";
constant	ad_digital_path :	std_logic_vector (6 downto	0)	:=	"0000101";
constant	ad_power_down : std_logic_vector	(6	downto 0) := "0000110";
constant	ad_digital_interface_format :	std_logic_vector (6 downto	0)	:=	"0000111";
constant	ad_sample_rate	: std_logic_vector (6 downto 0) := "0001000";
constant	ad_digital_interface_act :	std_logic_vector (6 downto	0)	:=	"0001001";
constant	ad_reset_reg :	std_logic_vector (6 downto	0)	:=	"0001111";

signal reg_left_lin_vol	: std_logic_vector (15 downto 0);
signal reg_right_lin_vol :	std_logic_vector (15 downto	0);
signal reg_left_head_vol: std_logic_vector (15 downto 0);
signal reg_right_head_vol : std_logic_vector	(15 downto 0);
signal reg_analog_path : std_logic_vector	(15 downto 0);
signal reg_digital_path	: std_logic_vector (15 downto 0);
signal reg_power_down :	std_logic_vector (15 downto 0);
signal reg_digital_interface_format	: std_logic_vector (15 downto 0);
signal reg_sample_rate : std_logic_vector	(15 downto 0);
signal reg_digital_interface_act	: std_logic_vector (15 downto 0);
signal reg_reset_reg	: std_logic_vector (15 downto 0);

signal line_in_mute : std_logic;
signal line_in_volume : std_logic_vector(4 downto 0);
signal headphone_volume : std_logic_vector(6 downto 0);
signal audio_in_sel : std_logic;
signal microphone_mute : std_logic;
signal microphone_boost : std_logic;
signal sample_rate : std_logic_vector(4 downto 0);
signal line_in_power_down : std_logic;
signal mic_in_power_down : std_logic;

signal cnt_clk : std_logic_vector (12 downto 0);
signal shft_reg : std_logic_vector (15 downto 0);

begin

-- 0 : 2wire, 1 : SPI
codec_mode <= '1';

-- nomal : 0, mute : 1
line_in_mute <= '0'; 

-- default : 10111 (0dB) , 1.5dB steps 
line_in_volume <= "10111"; 

-- default : 1111001 (0dB), 6dB step , mute : 0110000 (-73dB)
headphone_volume <= "1111001";

-- 0 : line, 1 : microphone
audio_in_sel <= '1';

-- 0 : nomal, 1 : mute
microphone_mute <= '0';

-- 0 : 0dB, 1 : 20dB
microphone_boost <= '0';

-- "00110" : ADC(8kHz)  DAC(8kHz),
-- "01100" : ADC(32kHz) DAC(32kHz),
-- "10001" : ADC(44.1kHz) DAC(44.1kHz)

sample_rate <= "00110";

-- line input power down (0:power on, 1:power down)
line_in_power_down <= '1';

-- mic input power down (0:power on, 1:power down)
mic_in_power_down <= '0';

reg_left_lin_vol(15 downto 9) <= ad_left_lin_vol;
reg_right_lin_vol(15 downto 9) <= ad_right_lin_vol;
reg_left_head_vol(15 downto 9) <= ad_left_head_vol;
reg_right_head_vol(15 downto 9) <= ad_right_head_vol;
reg_analog_path(15 downto 9) <= ad_analog_path;
reg_digital_path(15 downto 9) <= ad_digital_path;
reg_power_down(15 downto 9) <= ad_power_down;
reg_digital_interface_format(15 downto 9) <= ad_digital_interface_format;
reg_sample_rate(15 downto 9) <= ad_sample_rate;
reg_digital_interface_act(15 downto 9) <= ad_digital_interface_act;
reg_reset_reg(15 downto 9) <= ad_reset_reg;

reg_left_lin_vol(8 downto 0) <= '0' & line_in_mute & "00" & line_in_volume;
reg_right_lin_vol(8 downto 0) <= '0' & line_in_mute & "00" & line_in_volume;
reg_left_head_vol(8 downto 0) <= '0' & '1' & headphone_volume;
reg_right_head_vol(8 downto 0) <= '0' & '1' & headphone_volume;
reg_analog_path(8 downto 0) <= "0000" & "10" & audio_in_sel & microphone_mute & microphone_boost;
reg_digital_path(8 downto 0) <= "00000" & "0000";
reg_power_down(8 downto 0) <= '0' & "000000" & mic_in_power_down & line_in_power_down;
reg_digital_interface_format(8 downto 0) <= "00" & "1010011";
reg_sample_rate(8 downto 0) <= '0' & "00" & sample_rate & "1";
reg_digital_interface_act(8 downto 0) <= "011000001";
reg_reset_reg(8 downto 0) <= "000000000";

process (resetn, clk)
begin 
if resetn = '0' then
	cnt_clk <= (others => '0');
elsif clk'event and clk = '1' then
	if cnt_clk = "1010111111111" then
		cnt_clk <= cnt_clk;
	else
		cnt_clk <= cnt_clk + 1;
	end if;
end if;
end process;

process (resetn, clk)
begin
if resetn = '0' then
	codec_csn <= '1';
elsif clk'event and clk = '1' then
	if cnt_clk = "1010111111111" then
		codec_csn <= '1';
	elsif cnt_clk(8 downto 0) > "111111000" then
		codec_csn <= '1';
	else
		codec_csn <= '0';
	end if;
end if;
end process;

process (resetn, clk)
begin
if resetn = '0' then
	codec_sclk <= '0';
elsif clk'event and clk = '1' then
	if cnt_clk(4 downto 0) < "10000" then
		codec_sclk <= '0';
	else
		codec_sclk <= '1';
	end if;
end if;
end process;

process(resetn, clk)
begin
if resetn = '0' then
	shft_reg <= (others => '0');
elsif clk'event and clk = '1' then
	if cnt_clk(4 downto 0) = "11111" then
		shft_reg(15 downto 1) <= shft_reg(14 downto 0);
	elsif cnt_clk(8 downto 0) = "000000000" then
		case cnt_clk(12 downto 9) is
			when "0000" =>
				shft_reg <= reg_reset_reg;
			when "0001" =>
				shft_reg <= reg_left_lin_vol;
			when "0010" =>
				shft_reg <= reg_right_lin_vol;
			when "0011" =>
				shft_reg <= reg_left_head_vol;
			when "0100" =>
				shft_reg <= reg_right_head_vol;
			when "0101" =>
				shft_reg <= reg_analog_path;
			when "0110" =>
				shft_reg <= reg_digital_path;
			when "0111" =>
				shft_reg <= reg_power_down;
			when "1000" =>
				shft_reg <= reg_digital_interface_format;
			when "1001" =>
				shft_reg <= reg_sample_rate;
			when "1010" =>
				shft_reg <= reg_digital_interface_act;
			when others =>
				shft_reg <= (others => '1');				
		end case;
	end if;
end if;
end process;

codec_sdin <= shft_reg(15);

end a;
```

```vhdl
-- megafunction wizard: %ALTPLL%
-- GENERATION: STANDARD
-- VERSION: WM1.0
-- MODULE: altpll 

-- ============================================================
-- File Name: audio_clk.vhd
-- Megafunction Name(s):
-- 			altpll
-- ============================================================
-- ************************************************************
-- THIS IS A WIZARD-GENERATED FILE. DO NOT EDIT THIS FILE!
--
-- 6.0 Build 178 04/27/2006 SJ Full Version
-- ************************************************************


--Copyright (C) 1991-2006 Altera Corporation
--Your use of Altera Corporation's design tools, logic functions 
--and other software and tools, and its AMPP partner logic 
--functions, and any output files any of the foregoing 
--(including device programming or simulation files), and any 
--associated documentation or information are expressly subject 
--to the terms and conditions of the Altera Program License 
--Subscription Agreement, Altera MegaCore Function License 
--Agreement, or other applicable license agreement, including, 
--without limitation, that your use is for the sole purpose of 
--programming logic devices manufactured by Altera and sold by 
--Altera or its authorized distributors.  Please refer to the 
--applicable agreement for further details.


LIBRARY ieee;
USE ieee.std_logic_1164.all;

LIBRARY altera_mf;
USE altera_mf.all;

ENTITY audio_clk IS
	PORT
	(
		inclk0		: IN STD_LOGIC  := '0';
		c0		: OUT STD_LOGIC 
	);
END audio_clk;


ARCHITECTURE SYN OF audio_clk IS

	SIGNAL sub_wire0	: STD_LOGIC_VECTOR (5 DOWNTO 0);
	SIGNAL sub_wire1	: STD_LOGIC ;
	SIGNAL sub_wire2	: STD_LOGIC ;
	SIGNAL sub_wire3	: STD_LOGIC_VECTOR (1 DOWNTO 0);
	SIGNAL sub_wire4_bv	: BIT_VECTOR (0 DOWNTO 0);
	SIGNAL sub_wire4	: STD_LOGIC_VECTOR (0 DOWNTO 0);



	COMPONENT altpll
	GENERIC (
		clk0_divide_by		: NATURAL;
		clk0_duty_cycle		: NATURAL;
		clk0_multiply_by		: NATURAL;
		clk0_phase_shift		: STRING;
		compensate_clock		: STRING;
		inclk0_input_frequency		: NATURAL;
		intended_device_family		: STRING;
		lpm_type		: STRING;
		operation_mode		: STRING;
		pll_type		: STRING;
		port_activeclock		: STRING;
		port_areset		: STRING;
		port_clkbad0		: STRING;
		port_clkbad1		: STRING;
		port_clkloss		: STRING;
		port_clkswitch		: STRING;
		port_fbin		: STRING;
		port_inclk0		: STRING;
		port_inclk1		: STRING;
		port_locked		: STRING;
		port_pfdena		: STRING;
		port_pllena		: STRING;
		port_scanaclr		: STRING;
		port_scanclk		: STRING;
		port_scandata		: STRING;
		port_scandataout		: STRING;
		port_scandone		: STRING;
		port_scanread		: STRING;
		port_scanwrite		: STRING;
		port_clk0		: STRING;
		port_clk1		: STRING;
		port_clk2		: STRING;
		port_clk3		: STRING;
		port_clk4		: STRING;
		port_clk5		: STRING;
		port_clkena0		: STRING;
		port_clkena1		: STRING;
		port_clkena2		: STRING;
		port_clkena3		: STRING;
		port_clkena4		: STRING;
		port_clkena5		: STRING;
		port_enable0		: STRING;
		port_enable1		: STRING;
		port_extclk0		: STRING;
		port_extclk1		: STRING;
		port_extclk2		: STRING;
		port_extclk3		: STRING;
		port_extclkena0		: STRING;
		port_extclkena1		: STRING;
		port_extclkena2		: STRING;
		port_extclkena3		: STRING;
		port_sclkout0		: STRING;
		port_sclkout1		: STRING
	);
	PORT (
			inclk	: IN STD_LOGIC_VECTOR (1 DOWNTO 0);
			clk	: OUT STD_LOGIC_VECTOR (5 DOWNTO 0)
	);
	END COMPONENT;

BEGIN
	sub_wire4_bv(0 DOWNTO 0) <= "0";
	sub_wire4    <= To_stdlogicvector(sub_wire4_bv);
	sub_wire1    <= sub_wire0(0);
	c0    <= sub_wire1;
	sub_wire2    <= inclk0;
	sub_wire3    <= sub_wire4(0 DOWNTO 0) & sub_wire2;

	altpll_component : altpll
	GENERIC MAP (
		clk0_divide_by => 25,
		clk0_duty_cycle => 50,
		clk0_multiply_by => 6,
		clk0_phase_shift => "0",
		compensate_clock => "CLK0",
		inclk0_input_frequency => 20000,
		intended_device_family => "Cyclone II",
		lpm_type => "altpll",
		operation_mode => "NORMAL",
		pll_type => "FAST",
		port_activeclock => "PORT_UNUSED",
		port_areset => "PORT_UNUSED",
		port_clkbad0 => "PORT_UNUSED",
		port_clkbad1 => "PORT_UNUSED",
		port_clkloss => "PORT_UNUSED",
		port_clkswitch => "PORT_UNUSED",
		port_fbin => "PORT_UNUSED",
		port_inclk0 => "PORT_USED",
		port_inclk1 => "PORT_UNUSED",
		port_locked => "PORT_UNUSED",
		port_pfdena => "PORT_UNUSED",
		port_pllena => "PORT_UNUSED",
		port_scanaclr => "PORT_UNUSED",
		port_scanclk => "PORT_UNUSED",
		port_scandata => "PORT_UNUSED",
		port_scandataout => "PORT_UNUSED",
		port_scandone => "PORT_UNUSED",
		port_scanread => "PORT_UNUSED",
		port_scanwrite => "PORT_UNUSED",
		port_clk0 => "PORT_USED",
		port_clk1 => "PORT_UNUSED",
		port_clk2 => "PORT_UNUSED",
		port_clk3 => "PORT_UNUSED",
		port_clk4 => "PORT_UNUSED",
		port_clk5 => "PORT_UNUSED",
		port_clkena0 => "PORT_UNUSED",
		port_clkena1 => "PORT_UNUSED",
		port_clkena2 => "PORT_UNUSED",
		port_clkena3 => "PORT_UNUSED",
		port_clkena4 => "PORT_UNUSED",
		port_clkena5 => "PORT_UNUSED",
		port_enable0 => "PORT_UNUSED",
		port_enable1 => "PORT_UNUSED",
		port_extclk0 => "PORT_UNUSED",
		port_extclk1 => "PORT_UNUSED",
		port_extclk2 => "PORT_UNUSED",
		port_extclk3 => "PORT_UNUSED",
		port_extclkena0 => "PORT_UNUSED",
		port_extclkena1 => "PORT_UNUSED",
		port_extclkena2 => "PORT_UNUSED",
		port_extclkena3 => "PORT_UNUSED",
		port_sclkout0 => "PORT_UNUSED",
		port_sclkout1 => "PORT_UNUSED"
	)
	PORT MAP (
		inclk => sub_wire3,
		clk => sub_wire0
	);



END SYN;

-- ============================================================
-- CNX file retrieval info
-- ============================================================
-- Retrieval info: PRIVATE: ACTIVECLK_CHECK STRING "0"
-- Retrieval info: PRIVATE: BANDWIDTH STRING "1.000"
-- Retrieval info: PRIVATE: BANDWIDTH_FEATURE_ENABLED STRING "0"
-- Retrieval info: PRIVATE: BANDWIDTH_FREQ_UNIT STRING "MHz"
-- Retrieval info: PRIVATE: BANDWIDTH_PRESET STRING "Low"
-- Retrieval info: PRIVATE: BANDWIDTH_USE_AUTO STRING "1"
-- Retrieval info: PRIVATE: BANDWIDTH_USE_CUSTOM STRING "0"
-- Retrieval info: PRIVATE: BANDWIDTH_USE_PRESET STRING "0"
-- Retrieval info: PRIVATE: CLKBAD_SWITCHOVER_CHECK STRING "0"
-- Retrieval info: PRIVATE: CLKLOSS_CHECK STRING "0"
-- Retrieval info: PRIVATE: CLKSWITCH_CHECK STRING "1"
-- Retrieval info: PRIVATE: CNX_NO_COMPENSATE_RADIO STRING "0"
-- Retrieval info: PRIVATE: CREATE_CLKBAD_CHECK STRING "0"
-- Retrieval info: PRIVATE: CREATE_INCLK1_CHECK STRING "0"
-- Retrieval info: PRIVATE: CUR_DEDICATED_CLK STRING "c0"
-- Retrieval info: PRIVATE: CUR_FBIN_CLK STRING "e0"
-- Retrieval info: PRIVATE: DEVICE_SPEED_GRADE STRING "Any"
-- Retrieval info: PRIVATE: DEV_FAMILY STRING "Cyclone II"
-- Retrieval info: PRIVATE: DIV_FACTOR0 NUMERIC "1"
-- Retrieval info: PRIVATE: DUTY_CYCLE0 STRING "50.00000000"
-- Retrieval info: PRIVATE: EXT_FEEDBACK_RADIO STRING "0"
-- Retrieval info: PRIVATE: GLOCKED_COUNTER_EDIT_CHANGED STRING "1"
-- Retrieval info: PRIVATE: GLOCKED_FEATURE_ENABLED STRING "1"
-- Retrieval info: PRIVATE: GLOCKED_MODE_CHECK STRING "0"
-- Retrieval info: PRIVATE: GLOCK_COUNTER_EDIT NUMERIC "1048575"
-- Retrieval info: PRIVATE: HAS_MANUAL_SWITCHOVER STRING "1"
-- Retrieval info: PRIVATE: INCLK0_FREQ_EDIT STRING "50.000"
-- Retrieval info: PRIVATE: INCLK0_FREQ_UNIT_COMBO STRING "MHz"
-- Retrieval info: PRIVATE: INCLK1_FREQ_EDIT STRING "100.000"
-- Retrieval info: PRIVATE: INCLK1_FREQ_EDIT_CHANGED STRING "1"
-- Retrieval info: PRIVATE: INCLK1_FREQ_UNIT_CHANGED STRING "1"
-- Retrieval info: PRIVATE: INCLK1_FREQ_UNIT_COMBO STRING "MHz"
-- Retrieval info: PRIVATE: INT_FEEDBACK__MODE_RADIO STRING "1"
-- Retrieval info: PRIVATE: LOCKED_OUTPUT_CHECK STRING "0"
-- Retrieval info: PRIVATE: LONG_SCAN_RADIO STRING "1"
-- Retrieval info: PRIVATE: LVDS_MODE_DATA_RATE STRING "Not Available"
-- Retrieval info: PRIVATE: LVDS_MODE_DATA_RATE_DIRTY NUMERIC "0"
-- Retrieval info: PRIVATE: LVDS_PHASE_SHIFT_UNIT0 STRING "deg"
-- Retrieval info: PRIVATE: MIRROR_CLK0 STRING "0"
-- Retrieval info: PRIVATE: MULT_FACTOR0 NUMERIC "1"
-- Retrieval info: PRIVATE: NORMAL_MODE_RADIO STRING "1"
-- Retrieval info: PRIVATE: OUTPUT_FREQ0 STRING "12.00000000"
-- Retrieval info: PRIVATE: OUTPUT_FREQ_MODE0 STRING "1"
-- Retrieval info: PRIVATE: OUTPUT_FREQ_UNIT0 STRING "MHz"
-- Retrieval info: PRIVATE: PHASE_SHIFT0 STRING "0.00000000"
-- Retrieval info: PRIVATE: PHASE_SHIFT_UNIT0 STRING "deg"
-- Retrieval info: PRIVATE: PLL_ADVANCED_PARAM_CHECK STRING "0"
-- Retrieval info: PRIVATE: PLL_ARESET_CHECK STRING "0"
-- Retrieval info: PRIVATE: PLL_AUTOPLL_CHECK NUMERIC "1"
-- Retrieval info: PRIVATE: PLL_ENA_CHECK STRING "0"
-- Retrieval info: PRIVATE: PLL_ENHPLL_CHECK NUMERIC "0"
-- Retrieval info: PRIVATE: PLL_FASTPLL_CHECK NUMERIC "0"
-- Retrieval info: PRIVATE: PLL_LVDS_PLL_CHECK NUMERIC "0"
-- Retrieval info: PRIVATE: PLL_PFDENA_CHECK STRING "0"
-- Retrieval info: PRIVATE: PLL_TARGET_HARCOPY_CHECK NUMERIC "0"
-- Retrieval info: PRIVATE: PRIMARY_CLK_COMBO STRING "inclk0"
-- Retrieval info: PRIVATE: SACN_INPUTS_CHECK STRING "0"
-- Retrieval info: PRIVATE: SCAN_FEATURE_ENABLED STRING "0"
-- Retrieval info: PRIVATE: SELF_RESET_LOCK_LOSS STRING "0"
-- Retrieval info: PRIVATE: SHORT_SCAN_RADIO STRING "0"
-- Retrieval info: PRIVATE: SPREAD_FEATURE_ENABLED STRING "0"
-- Retrieval info: PRIVATE: SPREAD_FREQ STRING "50.000"
-- Retrieval info: PRIVATE: SPREAD_FREQ_UNIT STRING "KHz"
-- Retrieval info: PRIVATE: SPREAD_PERCENT STRING "0.500"
-- Retrieval info: PRIVATE: SPREAD_USE STRING "0"
-- Retrieval info: PRIVATE: SRC_SYNCH_COMP_RADIO STRING "0"
-- Retrieval info: PRIVATE: STICKY_CLK0 STRING "1"
-- Retrieval info: PRIVATE: SWITCHOVER_COUNT_EDIT NUMERIC "1"
-- Retrieval info: PRIVATE: SWITCHOVER_FEATURE_ENABLED STRING "1"
-- Retrieval info: PRIVATE: USE_CLK0 STRING "1"
-- Retrieval info: PRIVATE: USE_CLKENA0 STRING "0"
-- Retrieval info: PRIVATE: ZERO_DELAY_RADIO STRING "0"
-- Retrieval info: LIBRARY: altera_mf altera_mf.altera_mf_components.all
-- Retrieval info: CONSTANT: CLK0_DIVIDE_BY NUMERIC "25"
-- Retrieval info: CONSTANT: CLK0_DUTY_CYCLE NUMERIC "50"
-- Retrieval info: CONSTANT: CLK0_MULTIPLY_BY NUMERIC "6"
-- Retrieval info: CONSTANT: CLK0_PHASE_SHIFT STRING "0"
-- Retrieval info: CONSTANT: COMPENSATE_CLOCK STRING "CLK0"
-- Retrieval info: CONSTANT: INCLK0_INPUT_FREQUENCY NUMERIC "20000"
-- Retrieval info: CONSTANT: INTENDED_DEVICE_FAMILY STRING "Cyclone II"
-- Retrieval info: CONSTANT: LPM_TYPE STRING "altpll"
-- Retrieval info: CONSTANT: OPERATION_MODE STRING "NORMAL"
-- Retrieval info: CONSTANT: PLL_TYPE STRING "FAST"
-- Retrieval info: CONSTANT: PORT_ACTIVECLOCK STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_ARESET STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_CLKBAD0 STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_CLKBAD1 STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_CLKLOSS STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_CLKSWITCH STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_FBIN STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_INCLK0 STRING "PORT_USED"
-- Retrieval info: CONSTANT: PORT_INCLK1 STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_LOCKED STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_PFDENA STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_PLLENA STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_SCANACLR STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_SCANCLK STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_SCANDATA STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_SCANDATAOUT STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_SCANDONE STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_SCANREAD STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_SCANWRITE STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_clk0 STRING "PORT_USED"
-- Retrieval info: CONSTANT: PORT_clk1 STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_clk2 STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_clk3 STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_clk4 STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_clk5 STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_clkena0 STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_clkena1 STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_clkena2 STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_clkena3 STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_clkena4 STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_clkena5 STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_enable0 STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_enable1 STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_extclk0 STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_extclk1 STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_extclk2 STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_extclk3 STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_extclkena0 STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_extclkena1 STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_extclkena2 STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_extclkena3 STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_sclkout0 STRING "PORT_UNUSED"
-- Retrieval info: CONSTANT: PORT_sclkout1 STRING "PORT_UNUSED"
-- Retrieval info: USED_PORT: @clk 0 0 6 0 OUTPUT_CLK_EXT VCC "@clk[5..0]"
-- Retrieval info: USED_PORT: @extclk 0 0 4 0 OUTPUT_CLK_EXT VCC "@extclk[3..0]"
-- Retrieval info: USED_PORT: @inclk 0 0 2 0 INPUT_CLK_EXT VCC "@inclk[1..0]"
-- Retrieval info: USED_PORT: c0 0 0 0 0 OUTPUT_CLK_EXT VCC "c0"
-- Retrieval info: USED_PORT: inclk0 0 0 0 0 INPUT_CLK_EXT GND "inclk0"
-- Retrieval info: CONNECT: @inclk 0 0 1 0 inclk0 0 0 0 0
-- Retrieval info: CONNECT: c0 0 0 0 0 @clk 0 0 1 0
-- Retrieval info: CONNECT: @inclk 0 0 1 1 GND 0 0 0 0
-- Retrieval info: GEN_FILE: TYPE_NORMAL audio_clk.vhd TRUE FALSE
-- Retrieval info: GEN_FILE: TYPE_NORMAL audio_clk.ppf TRUE FALSE
-- Retrieval info: GEN_FILE: TYPE_NORMAL audio_clk.inc FALSE FALSE
-- Retrieval info: GEN_FILE: TYPE_NORMAL audio_clk.cmp TRUE FALSE
-- Retrieval info: GEN_FILE: TYPE_NORMAL audio_clk.bsf TRUE FALSE
-- Retrieval info: GEN_FILE: TYPE_NORMAL audio_clk_inst.vhd FALSE FALSE
-- Retrieval info: GEN_FILE: TYPE_NORMAL audio_clk_waveforms.html TRUE FALSE
-- Retrieval info: GEN_FILE: TYPE_NORMAL audio_clk_wave*.jpg FALSE FALSE
```

```vhdl
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;

entity audio_input is
port (
	resetn : in std_logic;
	
	codec_dout : in std_logic;
	codec_lrcout : in std_logic;
	codec_bclk : in std_logic;
	
	audio_din : out std_logic_vector(31 downto 0);
	audio_din_en : out std_logic
);
end audio_input;

architecture a of audio_input is

signal din_en : std_logic;
signal din_cnt : integer range 32 downto 0;
signal din_buff : std_logic_vector(31 downto 0);

begin

process (resetn, codec_bclk)
begin
if resetn = '0' then
	din_en <= '0';
elsif codec_bclk'event and codec_bclk = '1' then
	if codec_lrcout = '1' then
		din_en <= '1';
	elsif din_cnt = 32 then
		din_en <= '0';
	end if;
end if;
end process;

process (resetn, codec_bclk)
begin
if resetn = '0' then
	din_cnt <= 0;
elsif codec_bclk'event and codec_bclk = '1' then
	if din_en = '1' then
		if din_cnt = 32 then
			din_cnt <= 0;
		else
			din_cnt <= din_cnt + 1;
		end if;
	else
		din_cnt <= 0;
	end if;
end if;
end process;

process (resetn, codec_bclk)
begin
if resetn = '0' then
	din_buff <= (others => '0');
elsif codec_bclk'event and codec_bclk = '1' then
	if din_en = '1' then
		din_buff <= din_buff(30 downto 0) & codec_dout;
	else
		din_buff <= (others => '0');
	end if;
end if;
end process;

process (resetn, codec_bclk)
begin
if resetn = '0' then
	audio_din <= (others => '0');
elsif codec_bclk'event and codec_bclk = '1' then
	if din_cnt = 32 then
		audio_din <= din_buff(31 downto 0);
	end if;
end if;
end process;

process (resetn, codec_bclk)
begin
if resetn = '0' then
	audio_din_en <= '0';
elsif codec_bclk'event and codec_bclk = '1' then
	if din_cnt = 32 then
		audio_din_en <= '1';
	else
		audio_din_en <= '0';
	end if;
end if;
end process;

end a;
```

```vhdl
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;

entity audio_interface	is
port (
	resetn :	in	std_logic;
	clk :	in	std_logic;

	-- 0:2wire, 1:SPI  
	codec_mode : out std_logic;
	-- control port serial data clock
	codec_sclk : out std_logic;
	-- control port input latch/address select
	codec_csn :	out std_logic;
	-- control port serial data input
	codec_sdin : out std_logic;

	-- I2S format serial data input
	codec_din :	out std_logic;
	-- I2S format serial data output
	codec_dout : in std_logic;
	-- I2S DAC-word clock signal
	codec_lrcin	: in	std_logic;
	-- I2S ADC-word clock signal
	codec_lrcout :	in std_logic;
	-- I2S serial-bit clock
	codec_bclk : in std_logic;
	
	audio_din : out std_logic_vector(31 downto 0);
	audio_din_en : out std_logic;
	audio_dout_en : out std_logic;
	audio_dout : in std_logic_vector(31 downto 0)
);
end entity audio_interface;

architecture a of audio_interface is
   
component audio_setup is
port (
	resetn :	in	std_logic;
	clk :	in	std_logic;

	-- 0:2wire, 1:SPI  
	codec_mode : out std_logic;
	-- control port serial data clock
	codec_sclk : out std_logic;
	-- control port input latch/address select
	codec_csn :	out std_logic;
	-- control port serial data input
	codec_sdin : out std_logic
);
end component;

component audio_input is
port (
	resetn : in std_logic;
	
	codec_dout : in std_logic;
	codec_lrcout : in std_logic;
	codec_bclk : in std_logic;
	
	audio_din : out std_logic_vector(31 downto 0);
	audio_din_en : out std_logic
);
end component;

component audio_output is
port (
	resetn : in std_logic;
	
	codec_din : out std_logic;
	codec_lrcin : in std_logic;
	codec_bclk : in std_logic;
	
	audio_dout : in std_logic_vector(31 downto 0)
);
end component;


begin

audio_dout_en <= codec_lrcin;

u0 : audio_setup
port map (
	resetn => resetn,
	clk => clk,
	
	codec_mode => codec_mode,
	codec_sclk => codec_sclk,
	codec_csn => codec_csn,
	codec_sdin => codec_sdin
);

u1 : audio_input 
port map (
	resetn => resetn,
	
	codec_dout => codec_dout,
	codec_lrcout => codec_lrcout,
	codec_bclk => codec_bclk,
	
	audio_din => audio_din,
	audio_din_en => audio_din_en
);

u2 : audio_output
port map (
	resetn => resetn,
	
	codec_din => codec_din,
	codec_lrcin => codec_lrcin,
	codec_bclk => codec_bclk,
	
	audio_dout => audio_dout
);

end architecture a;
```

```vhdl
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;

entity audio_output is
port (
	resetn : in std_logic;
	
	codec_din : out std_logic;
	codec_lrcin : in std_logic;
	codec_bclk : in std_logic;
	
	audio_dout : in std_logic_vector(31 downto 0)
);
end audio_output;

architecture a of audio_output is

signal dout_buff : std_logic_vector(31 downto 0);
signal dout_en : std_logic;
signal dout_cnt : integer range 31 downto 0;

begin

process (resetn, codec_bclk)
begin
if resetn = '0' then
	dout_buff <= (others => '0');
elsif codec_bclk'event and codec_bclk = '1' then
	if codec_lrcin = '1' then
		dout_buff <= audio_dout;
	elsif dout_en = '1' then
		dout_buff <= dout_buff(30 downto 0) & '0';
	end if;
end if;
end process;

process (resetn, codec_bclk)
begin
if resetn = '0' then
	codec_din <= '0';
elsif codec_bclk'event and codec_bclk = '0' then
	codec_din <= dout_buff(31);
end if;
end process;

process (resetn, codec_bclk)
begin
if resetn = '0' then
	dout_en <= '0';
elsif codec_bclk'event and codec_bclk = '1' then
	if codec_lrcin = '1' then
		dout_en <= '1';
	elsif dout_cnt = 31 then
		dout_en <= '0';
	end if;
end if;
end process;

process (resetn, codec_bclk)
begin
if resetn = '0' then
	dout_cnt <= 0;
elsif codec_bclk'event and codec_bclk = '1' then
	if dout_en = '1' then
		if dout_cnt = 31 then
			dout_cnt <= 0;
		else
			dout_cnt <= dout_cnt + 1;
		end if;
	else
		dout_cnt <= 0;
	end if;
end if;
end process;

end a;
```



## Verilog

```verilog
`timescale 1ns/1ps

module audio_setup (
    input  wire resetn,
    input  wire clk,
    output wire codec_mode,
    output reg  codec_sclk,
    output reg  codec_csn,
    output wire codec_sdin
);

    localparam [6:0] AD_LEFT_LIN_VOL             = 7'b0000000;
    localparam [6:0] AD_RIGHT_LIN_VOL            = 7'b0000001;
    localparam [6:0] AD_LEFT_HEAD_VOL            = 7'b0000010;
    localparam [6:0] AD_RIGHT_HEAD_VOL           = 7'b0000011;
    localparam [6:0] AD_ANALOG_PATH              = 7'b0000100;
    localparam [6:0] AD_DIGITAL_PATH             = 7'b0000101;
    localparam [6:0] AD_POWER_DOWN               = 7'b0000110;
    localparam [6:0] AD_DIGITAL_INTERFACE_FORMAT = 7'b0000111;
    localparam [6:0] AD_SAMPLE_RATE              = 7'b0001000;
    localparam [6:0] AD_DIGITAL_INTERFACE_ACT    = 7'b0001001;
    localparam [6:0] AD_RESET_REG                = 7'b0001111;

    wire [15:0] reg_left_lin_vol;
    wire [15:0] reg_right_lin_vol;
    wire [15:0] reg_left_head_vol;
    wire [15:0] reg_right_head_vol;
    wire [15:0] reg_analog_path;
    wire [15:0] reg_digital_path;
    wire [15:0] reg_power_down;
    wire [15:0] reg_digital_interface_format;
    wire [15:0] reg_sample_rate;
    wire [15:0] reg_digital_interface_act;
    wire [15:0] reg_reset_reg;

    reg [12:0] cnt_clk;
    reg [15:0] shft_reg;

    assign codec_mode = 1'b1;

    assign reg_left_lin_vol             = {AD_LEFT_LIN_VOL, 1'b0, 1'b0, 2'b00, 5'b10111};
    assign reg_right_lin_vol            = {AD_RIGHT_LIN_VOL, 1'b0, 1'b0, 2'b00, 5'b10111};
    assign reg_left_head_vol            = {AD_LEFT_HEAD_VOL, 1'b0, 1'b1, 7'b1111001};
    assign reg_right_head_vol           = {AD_RIGHT_HEAD_VOL, 1'b0, 1'b1, 7'b1111001};
    assign reg_analog_path              = {AD_ANALOG_PATH, 4'b0000, 2'b10, 1'b1, 1'b0, 1'b0};
    assign reg_digital_path             = {AD_DIGITAL_PATH, 9'b000000000};
    assign reg_power_down               = {AD_POWER_DOWN, 1'b0, 6'b000000, 1'b0, 1'b1};
    assign reg_digital_interface_format = {AD_DIGITAL_INTERFACE_FORMAT, 2'b00, 7'b1010011};
    assign reg_sample_rate              = {AD_SAMPLE_RATE, 1'b0, 2'b00, 5'b00110, 1'b1};
    assign reg_digital_interface_act    = {AD_DIGITAL_INTERFACE_ACT, 9'b011000001};
    assign reg_reset_reg                = {AD_RESET_REG, 9'b000000000};

    always @(posedge clk or negedge resetn) begin
        if (resetn == 1'b0) begin
            cnt_clk <= 13'd0;
        end else if (cnt_clk == 13'b1010111111111) begin
            cnt_clk <= cnt_clk;
        end else begin
            cnt_clk <= cnt_clk + 13'd1;
        end
    end

    always @(posedge clk or negedge resetn) begin
        if (resetn == 1'b0) begin
            codec_csn <= 1'b1;
        end else if (cnt_clk == 13'b1010111111111) begin
            codec_csn <= 1'b1;
        end else if (cnt_clk[8:0] > 9'b111111000) begin
            codec_csn <= 1'b1;
        end else begin
            codec_csn <= 1'b0;
        end
    end

    always @(posedge clk or negedge resetn) begin
        if (resetn == 1'b0) begin
            codec_sclk <= 1'b0;
        end else if (cnt_clk[4:0] < 5'b10000) begin
            codec_sclk <= 1'b0;
        end else begin
            codec_sclk <= 1'b1;
        end
    end

    always @(posedge clk or negedge resetn) begin
        if (resetn == 1'b0) begin
            shft_reg <= 16'd0;
        end else if (cnt_clk[4:0] == 5'b11111) begin
            shft_reg[15:1] <= shft_reg[14:0];
        end else if (cnt_clk[8:0] == 9'd0) begin
            case (cnt_clk[12:9])
                4'b0000: shft_reg <= reg_reset_reg;
                4'b0001: shft_reg <= reg_left_lin_vol;
                4'b0010: shft_reg <= reg_right_lin_vol;
                4'b0011: shft_reg <= reg_left_head_vol;
                4'b0100: shft_reg <= reg_right_head_vol;
                4'b0101: shft_reg <= reg_analog_path;
                4'b0110: shft_reg <= reg_digital_path;
                4'b0111: shft_reg <= reg_power_down;
                4'b1000: shft_reg <= reg_digital_interface_format;
                4'b1001: shft_reg <= reg_sample_rate;
                4'b1010: shft_reg <= reg_digital_interface_act;
                default: shft_reg <= 16'hFFFF;
            endcase
        end
    end

    assign codec_sdin = shft_reg[15];

endmodule
```

```verilog
`timescale 1ps/1ps

module audio_clk (
    input  wire inclk0,
    output wire c0
);

    wire [5:0] sub_wire0;
    wire       sub_wire1;
    wire       sub_wire2;
    wire [1:0] sub_wire3;
    wire [0:0] sub_wire4;

    assign sub_wire2 = inclk0;
    assign sub_wire4 = 1'b0;
    assign sub_wire3 = {sub_wire4, sub_wire2};
    assign sub_wire1 = sub_wire0[0];
    assign c0 = sub_wire1;

    altpll #(
        .clk0_divide_by(25),
        .clk0_duty_cycle(50),
        .clk0_multiply_by(6),
        .clk0_phase_shift("0"),
        .compensate_clock("CLK0"),
        .inclk0_input_frequency(20000),
        .intended_device_family("Cyclone II"),
        .lpm_type("altpll"),
        .operation_mode("NORMAL"),
        .pll_type("FAST"),
        .port_activeclock("PORT_UNUSED"),
        .port_areset("PORT_UNUSED"),
        .port_clkbad0("PORT_UNUSED"),
        .port_clkbad1("PORT_UNUSED"),
        .port_clkloss("PORT_UNUSED"),
        .port_clkswitch("PORT_UNUSED"),
        .port_fbin("PORT_UNUSED"),
        .port_inclk0("PORT_USED"),
        .port_inclk1("PORT_UNUSED"),
        .port_locked("PORT_UNUSED"),
        .port_pfdena("PORT_UNUSED"),
        .port_pllena("PORT_UNUSED"),
        .port_scanaclr("PORT_UNUSED"),
        .port_scanclk("PORT_UNUSED"),
        .port_scandata("PORT_UNUSED"),
        .port_scandataout("PORT_UNUSED"),
        .port_scandone("PORT_UNUSED"),
        .port_scanread("PORT_UNUSED"),
        .port_scanwrite("PORT_UNUSED"),
        .port_clk0("PORT_USED"),
        .port_clk1("PORT_UNUSED"),
        .port_clk2("PORT_UNUSED"),
        .port_clk3("PORT_UNUSED"),
        .port_clk4("PORT_UNUSED"),
        .port_clk5("PORT_UNUSED"),
        .port_clkena0("PORT_UNUSED"),
        .port_clkena1("PORT_UNUSED"),
        .port_clkena2("PORT_UNUSED"),
        .port_clkena3("PORT_UNUSED"),
        .port_clkena4("PORT_UNUSED"),
        .port_clkena5("PORT_UNUSED"),
        .port_enable0("PORT_UNUSED"),
        .port_enable1("PORT_UNUSED"),
        .port_extclk0("PORT_UNUSED"),
        .port_extclk1("PORT_UNUSED"),
        .port_extclk2("PORT_UNUSED"),
        .port_extclk3("PORT_UNUSED"),
        .port_extclkena0("PORT_UNUSED"),
        .port_extclkena1("PORT_UNUSED"),
        .port_extclkena2("PORT_UNUSED"),
        .port_extclkena3("PORT_UNUSED"),
        .port_sclkout0("PORT_UNUSED"),
        .port_sclkout1("PORT_UNUSED")
    ) altpll_component (
        .inclk(sub_wire3),
        .clk  (sub_wire0)
    );

endmodule
```

```verilog
`timescale 1ns/1ps

module audio_input (
    input  wire        resetn,
    input  wire        codec_dout,
    input  wire        codec_lrcout,
    input  wire        codec_bclk,
    output reg  [31:0] audio_din,
    output reg         audio_din_en
);

    reg        din_en;
    reg [5:0]  din_cnt;
    reg [31:0] din_buff;

    always @(posedge codec_bclk or negedge resetn) begin
        if (resetn == 1'b0) begin
            din_en <= 1'b0;
        end else if (codec_lrcout == 1'b1) begin
            din_en <= 1'b1;
        end else if (din_cnt == 6'd32) begin
            din_en <= 1'b0;
        end
    end

    always @(posedge codec_bclk or negedge resetn) begin
        if (resetn == 1'b0) begin
            din_cnt <= 6'd0;
        end else if (din_en == 1'b1) begin
            if (din_cnt == 6'd32) begin
                din_cnt <= 6'd0;
            end else begin
                din_cnt <= din_cnt + 6'd1;
            end
        end else begin
            din_cnt <= 6'd0;
        end
    end

    always @(posedge codec_bclk or negedge resetn) begin
        if (resetn == 1'b0) begin
            din_buff <= 32'd0;
        end else if (din_en == 1'b1) begin
            din_buff <= {din_buff[30:0], codec_dout};
        end else begin
            din_buff <= 32'd0;
        end
    end

    always @(posedge codec_bclk or negedge resetn) begin
        if (resetn == 1'b0) begin
            audio_din <= 32'd0;
        end else if (din_cnt == 6'd32) begin
            audio_din <= din_buff;
        end
    end

    always @(posedge codec_bclk or negedge resetn) begin
        if (resetn == 1'b0) begin
            audio_din_en <= 1'b0;
        end else if (din_cnt == 6'd32) begin
            audio_din_en <= 1'b1;
        end else begin
            audio_din_en <= 1'b0;
        end
    end

endmodule
```

```verilog
`timescale 1ns/1ps

module audio_interface (
    input  wire        resetn,
    input  wire        clk,
    output wire        codec_mode,
    output wire        codec_sclk,
    output wire        codec_csn,
    output wire        codec_sdin,
    output wire        codec_din,
    input  wire        codec_dout,
    input  wire        codec_lrcin,
    input  wire        codec_lrcout,
    input  wire        codec_bclk,
    output wire [31:0] audio_din,
    output wire        audio_din_en,
    output wire        audio_dout_en,
    input  wire [31:0] audio_dout
);

    assign audio_dout_en = codec_lrcin;

    audio_setup u0 (
        .resetn     (resetn),
        .clk        (clk),
        .codec_mode (codec_mode),
        .codec_sclk (codec_sclk),
        .codec_csn  (codec_csn),
        .codec_sdin (codec_sdin)
    );

    audio_input u1 (
        .resetn       (resetn),
        .codec_dout   (codec_dout),
        .codec_lrcout (codec_lrcout),
        .codec_bclk   (codec_bclk),
        .audio_din    (audio_din),
        .audio_din_en (audio_din_en)
    );

    audio_output u2 (
        .resetn     (resetn),
        .codec_din  (codec_din),
        .codec_lrcin(codec_lrcin),
        .codec_bclk (codec_bclk),
        .audio_dout (audio_dout)
    );

endmodule
```

```verilog
`timescale 1ns/1ps

module audio_output (
    input  wire        resetn,
    output reg         codec_din,
    input  wire        codec_lrcin,
    input  wire        codec_bclk,
    input  wire [31:0] audio_dout
);

    reg [31:0] dout_buff;
    reg        dout_en;
    reg [4:0]  dout_cnt;

    always @(posedge codec_bclk or negedge resetn) begin
        if (resetn == 1'b0) begin
            dout_buff <= 32'd0;
        end else if (codec_lrcin == 1'b1) begin
            dout_buff <= audio_dout;
        end else if (dout_en == 1'b1) begin
            dout_buff <= {dout_buff[30:0], 1'b0};
        end
    end

    always @(negedge codec_bclk or negedge resetn) begin
        if (resetn == 1'b0) begin
            codec_din <= 1'b0;
        end else begin
            codec_din <= dout_buff[31];
        end
    end

    always @(posedge codec_bclk or negedge resetn) begin
        if (resetn == 1'b0) begin
            dout_en <= 1'b0;
        end else if (codec_lrcin == 1'b1) begin
            dout_en <= 1'b1;
        end else if (dout_cnt == 5'd31) begin
            dout_en <= 1'b0;
        end
    end

    always @(posedge codec_bclk or negedge resetn) begin
        if (resetn == 1'b0) begin
            dout_cnt <= 5'd0;
        end else if (dout_en == 1'b1) begin
            if (dout_cnt == 5'd31) begin
                dout_cnt <= 5'd0;
            end else begin
                dout_cnt <= dout_cnt + 5'd1;
            end
        end else begin
            dout_cnt <= 5'd0;
        end
    end

endmodule
```




