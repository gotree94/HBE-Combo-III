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
