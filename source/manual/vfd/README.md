# VFD

# CLOCK : 09 : 

## PIN MAP

```
set_location_assignment PIN_K3 -to vfd_data[1]
set_location_assignment PIN_J4 -to vfd_rw
set_location_assignment PIN_D3 -to ~nCSO~
set_location_assignment PIN_L2 -to vfd_data[5]
set_location_assignment PIN_K4 -to vfd_data[0]
set_location_assignment PIN_AE24 -to ~LVDS195p/nCEO~
set_location_assignment PIN_K5 -to vfd_e
set_location_assignment PIN_K2 -to vfd_data[2]
set_location_assignment PIN_L3 -to vfd_data[4]
set_location_assignment PIN_N2 -to clk
set_location_assignment PIN_K8 -to vfd_data[6]
set_location_assignment PIN_J5 -to vfd_rs
set_location_assignment PIN_V4 -to rst
set_location_assignment PIN_E3 -to ~ASDO~
set_location_assignment PIN_K1 -to vfd_data[3]
set_location_assignment PIN_K7 -to vfd_data[7]
```

```VHDL
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;

entity vfd_demo is
generic(
	cnt_max : integer := 4; 
	lcd_char : integer := 16;
	stable_delay : integer := 19;
	display_delay : integer := 399 
);
port(
	clk : in std_logic;			-- 1MHz Clock	
	rst	: in std_logic;

	vfd_e : out std_logic;
	vfd_rs : out std_logic;
	vfd_rw : out std_logic;
	vfd_data : out std_logic_vector(7 downto 0)
);
end vfd_demo;

architecture a of vfd_demo is

type lcd_state is ( 
	delay_20m, 
	function_set,
	entry_mode, 
	disp_on, 
	disp_line1, 
	disp_line2, 
	delay_2s, 
	brightness_set 
);

signal lcd_routine : lcd_state;
signal cnt_clk : integer range 0 to cnt_max;
signal cnt_clk_half : integer range 0 to cnt_max;

signal cnt_delay_20m : integer range 0 to stable_delay;
signal cnt_delay_2s : integer range 0 to display_delay;
signal cnt_line : integer range 0 to lcd_char;
signal cnt_brightness : std_logic_vector(1 downto 0);

type ar_lcd_data is array (0 to lcd_char) of std_logic_vector(7 downto 0);
signal reg_lcd_data1 : ar_lcd_data;
signal reg_lcd_data2 : ar_lcd_data;

signal cnt	: integer range 0 to 499;
signal clk_d	: std_logic;

begin

vfd_rw <= '0';

reg_lcd_data1(0)  <= "10000000";  -- line1 address
reg_lcd_data1(1)  <= "01010111";	-- W
reg_lcd_data1(2)  <= "01100101";	-- e
reg_lcd_data1(3)  <= "01101100";	-- l
reg_lcd_data1(4)  <= "01100011";	-- c
reg_lcd_data1(5)  <= "01101111";	-- o
reg_lcd_data1(6)  <= "01101101";	-- m
reg_lcd_data1(7)  <= "01100101";	-- e
reg_lcd_data1(8)  <= "00100000";	-- 
reg_lcd_data1(9)  <= "01001000";	-- H
reg_lcd_data1(10) <= "01100001";	-- a 
reg_lcd_data1(11) <= "01101110";	-- n
reg_lcd_data1(12) <= "01100010";	-- b
reg_lcd_data1(13) <= "01100001";	-- a
reg_lcd_data1(14) <= "01100011";	-- c
reg_lcd_data1(15) <= "01101011";	-- k
reg_lcd_data1(16) <= "00100001";	-- !

reg_lcd_data2(0)  <= "11000000";  -- line2 address
reg_lcd_data2(1)  <= "01001000";	-- H
reg_lcd_data2(2)  <= "01000010";	-- B
reg_lcd_data2(3)  <= "01000101";	-- E
reg_lcd_data2(4)  <= "00101101";	-- -
reg_lcd_data2(5)  <= "01000011";	-- C
reg_lcd_data2(6)  <= "01101111";	-- o
reg_lcd_data2(7)  <= "01101101";	-- m
reg_lcd_data2(8)  <= "01100010";	-- b
reg_lcd_data2(9)  <= "01101111";	-- o
reg_lcd_data2(10) <= "00101101";	-- -
reg_lcd_data2(11) <= "00110011";	-- II
reg_lcd_data2(12) <= "00100000";	-- 
reg_lcd_data2(13) <= "01000100";	-- D
reg_lcd_data2(14) <= "01100101";	-- e
reg_lcd_data2(15) <= "01101101";	-- m
reg_lcd_data2(16) <= "01101111";	-- o

process(clk)
begin
if clk'event and clk = '1' then
	if cnt = 499 then
		clk_d <= not clk_d;
		cnt <= 0;
	else
		cnt <= cnt + 1;
	end if;
end if;
end process;

process (rst, clk_d)
begin
	if rst= '1' then
		cnt_clk <= 0;
	elsif clk_d'event and clk_d = '1' then
		if cnt_clk = cnt_max then
			cnt_clk <= 0;
		else
			cnt_clk <= cnt_clk + 1;
		end if;
	end if;
end process;

process (rst, clk_d)
begin
	if rst= '1' then
		cnt_delay_20m <= 0;
	elsif clk_d'event and clk_d = '1' then
		if lcd_routine = delay_20m then
			if cnt_clk = cnt_max then
				if cnt_delay_20m = stable_delay then
					cnt_delay_20m <= 0;
				else
					cnt_delay_20m <= cnt_delay_20m + 1;
				end if;
			end if;
		else
			cnt_delay_20m <= 0;
		end if;
	end if;
end process;

process (rst, clk_d)
begin
	if rst= '1' then
		cnt_delay_2s <= 0;
	elsif clk_d'event and clk_d = '1' then
		if lcd_routine = delay_2s then
			if cnt_clk = cnt_max then
				if cnt_delay_2s = display_delay then
					cnt_delay_2s <= 0;
				else
					cnt_delay_2s <= cnt_delay_2s + 1;
				end if;
			end if;
		else
			cnt_delay_2s <= 0;
		end if;
	end if;
end process;

process (rst, clk_d)
begin
	if rst= '1' then
		cnt_line <= 0;
	elsif clk_d'event and clk_d = '1' then
		if lcd_routine = disp_line1 or lcd_routine = disp_line2 then
			if cnt_clk = cnt_max then
				if cnt_line = lcd_char then
					cnt_line <= 0;
				else
					cnt_line <= cnt_line + 1;
				end if;
			end if;
		else
			cnt_line <= 0;
		end if;
	end if;
end process;

process (rst, clk_d)
begin
	if rst= '1' then
		lcd_routine <= delay_20m;
	elsif clk_d'event and clk_d = '1' then
		if cnt_clk = cnt_max then
			case lcd_routine is
				when delay_20m =>
					if cnt_delay_20m = stable_delay then
						lcd_routine <= function_set;
					end if;
				when function_set =>
					lcd_routine <= entry_mode;
				when entry_mode =>
					lcd_routine <= disp_on;
				when disp_on =>
					lcd_routine <= disp_line1;
				when disp_line1 =>
					if cnt_line = lcd_char then
						lcd_routine <= disp_line2;
					end if;
				when disp_line2 =>
					if cnt_line = lcd_char then
						lcd_routine <= delay_2s;
					end if;
				when delay_2s =>
					if cnt_delay_2s = display_delay then
						lcd_routine <= brightness_set;
					end if;
				when brightness_set =>
					lcd_routine <= delay_2s;
			end case;
		end if;
	end if;
end process; 		

cnt_clk_half <= cnt_max - 1;
						
process (rst, clk_d)
begin
	if rst= '1' then
		vfd_e <= '0';
	elsif clk_d'event and clk_d = '1' then
		case lcd_routine is
			when delay_20m =>
				vfd_e <= '0';
			when function_set to disp_line2 =>
				if cnt_clk >= 1 and (cnt_clk <= cnt_clk_half) then
					vfd_e <= '1';
				else
					vfd_e <= '0';
				end if;
			when delay_2s =>
				vfd_e <= '0';
			when brightness_set =>
				if cnt_clk >= 1 and (cnt_clk <= cnt_clk_half) then
					vfd_e <= '1';
				else
					vfd_e <= '0';
				end if;
		end case;
	end if;
end process;				
					
process (rst, clk_d)
begin
	if rst= '1' then
		vfd_rs <= '0';
	elsif clk_d'event and clk_d = '1' then
		if lcd_routine = disp_line1 or lcd_routine = disp_line2 then
			if cnt_line = 0 then
				vfd_rs <= '0';
			else
				vfd_rs <= '1';
			end if;
		else
			vfd_rs <= '0';
		end if;
	end if;
end process;

process (rst, clk_d)
begin
	if rst = '1' then
		cnt_brightness <= "00";
	elsif clk_d'event and clk_d = '1' then
		if lcd_routine = brightness_set then
			if cnt_brightness = "11" then
				cnt_brightness <= "00";
			else
				cnt_brightness <= cnt_brightness + 1;
			end if;
		end if;
	end if;
end process;


process (rst, clk_d)
begin
	if rst= '1' then
		vfd_data <= "00000000";
	elsif clk_d'event and clk_d = '1' then
		case lcd_routine is
			when delay_20m =>
				vfd_data <= "00000000";
			when function_set =>
				vfd_data <= "00111000";
			when entry_mode =>
				vfd_data <= "00000110";
			when disp_on =>
				vfd_data <= "00001100";
			when disp_line1 =>
				vfd_data <= reg_lcd_data1(cnt_line);
			when disp_line2 =>
				vfd_data <= reg_lcd_data2(cnt_line);
			when delay_2s =>
				vfd_data <= "00000000";
			when brightness_set =>
				vfd_data <= "001110" & cnt_brightness;
		end case;
	end if;
end process; 	


end a;
```

```verilog
module vfd_demo #(
    parameter integer cnt_max       = 4,
    parameter integer lcd_char      = 16,
    parameter integer stable_delay  = 19,
    parameter integer display_delay = 399
)(
    input  wire       clk,
    input  wire       rst,
    output reg        vfd_e,
    output reg        vfd_rs,
    output wire       vfd_rw,
    output reg  [7:0] vfd_data
);

    localparam [2:0]
        DELAY_20M      = 3'd0,
        FUNCTION_SET   = 3'd1,
        ENTRY_MODE     = 3'd2,
        DISP_ON        = 3'd3,
        DISP_LINE1     = 3'd4,
        DISP_LINE2     = 3'd5,
        DELAY_2S       = 3'd6,
        BRIGHTNESS_SET = 3'd7;

    reg [2:0]  lcd_routine;
    reg [31:0] cnt_clk;
    wire [31:0] cnt_clk_half;

    reg [31:0] cnt_delay_20m;
    reg [31:0] cnt_delay_2s;
    reg [31:0] cnt_line;
    reg [1:0]  cnt_brightness;

    reg [7:0] reg_lcd_data1 [0:16];
    reg [7:0] reg_lcd_data2 [0:16];

    reg [8:0] cnt;
    reg       clk_d;

    assign vfd_rw = 1'b0;
    assign cnt_clk_half = cnt_max - 1;

    initial begin
        clk_d = 1'b0;
        cnt   = 9'd0;

        reg_lcd_data1[0]  = 8'b10000000; // line1 address
        reg_lcd_data1[1]  = 8'b01010111; // W
        reg_lcd_data1[2]  = 8'b01100101; // e
        reg_lcd_data1[3]  = 8'b01101100; // l
        reg_lcd_data1[4]  = 8'b01100011; // c
        reg_lcd_data1[5]  = 8'b01101111; // o
        reg_lcd_data1[6]  = 8'b01101101; // m
        reg_lcd_data1[7]  = 8'b01100101; // e
        reg_lcd_data1[8]  = 8'b00100000; //
        reg_lcd_data1[9]  = 8'b01001000; // H
        reg_lcd_data1[10] = 8'b01100001; // a
        reg_lcd_data1[11] = 8'b01101110; // n
        reg_lcd_data1[12] = 8'b01100010; // b
        reg_lcd_data1[13] = 8'b01100001; // a
        reg_lcd_data1[14] = 8'b01100011; // c
        reg_lcd_data1[15] = 8'b01101011; // k
        reg_lcd_data1[16] = 8'b00100001; // !

        reg_lcd_data2[0]  = 8'b11000000; // line2 address
        reg_lcd_data2[1]  = 8'b01001000; // H
        reg_lcd_data2[2]  = 8'b01000010; // B
        reg_lcd_data2[3]  = 8'b01000101; // E
        reg_lcd_data2[4]  = 8'b00101101; // -
        reg_lcd_data2[5]  = 8'b01000011; // C
        reg_lcd_data2[6]  = 8'b01101111; // o
        reg_lcd_data2[7]  = 8'b01101101; // m
        reg_lcd_data2[8]  = 8'b01100010; // b
        reg_lcd_data2[9]  = 8'b01101111; // o
        reg_lcd_data2[10] = 8'b00101101; // -
        reg_lcd_data2[11] = 8'b00110011; // II
        reg_lcd_data2[12] = 8'b00100000; //
        reg_lcd_data2[13] = 8'b01000100; // D
        reg_lcd_data2[14] = 8'b01100101; // e
        reg_lcd_data2[15] = 8'b01101101; // m
        reg_lcd_data2[16] = 8'b01101111; // o
    end

    always @(posedge clk) begin
        if (cnt == 9'd499) begin
            clk_d <= ~clk_d;
            cnt   <= 9'd0;
        end else begin
            cnt <= cnt + 9'd1;
        end
    end

    always @(posedge clk_d or posedge rst) begin
        if (rst) begin
            cnt_clk <= 0;
        end else if (cnt_clk == cnt_max) begin
            cnt_clk <= 0;
        end else begin
            cnt_clk <= cnt_clk + 1;
        end
    end

    always @(posedge clk_d or posedge rst) begin
        if (rst) begin
            cnt_delay_20m <= 0;
        end else if (lcd_routine == DELAY_20M) begin
            if (cnt_clk == cnt_max) begin
                if (cnt_delay_20m == stable_delay)
                    cnt_delay_20m <= 0;
                else
                    cnt_delay_20m <= cnt_delay_20m + 1;
            end
        end else begin
            cnt_delay_20m <= 0;
        end
    end

    always @(posedge clk_d or posedge rst) begin
        if (rst) begin
            cnt_delay_2s <= 0;
        end else if (lcd_routine == DELAY_2S) begin
            if (cnt_clk == cnt_max) begin
                if (cnt_delay_2s == display_delay)
                    cnt_delay_2s <= 0;
                else
                    cnt_delay_2s <= cnt_delay_2s + 1;
            end
        end else begin
            cnt_delay_2s <= 0;
        end
    end

    always @(posedge clk_d or posedge rst) begin
        if (rst) begin
            cnt_line <= 0;
        end else if (lcd_routine == DISP_LINE1 || lcd_routine == DISP_LINE2) begin
            if (cnt_clk == cnt_max) begin
                if (cnt_line == lcd_char)
                    cnt_line <= 0;
                else
                    cnt_line <= cnt_line + 1;
            end
        end else begin
            cnt_line <= 0;
        end
    end

    always @(posedge clk_d or posedge rst) begin
        if (rst) begin
            lcd_routine <= DELAY_20M;
        end else if (cnt_clk == cnt_max) begin
            case (lcd_routine)
                DELAY_20M: begin
                    if (cnt_delay_20m == stable_delay)
                        lcd_routine <= FUNCTION_SET;
                end
                FUNCTION_SET: begin
                    lcd_routine <= ENTRY_MODE;
                end
                ENTRY_MODE: begin
                    lcd_routine <= DISP_ON;
                end
                DISP_ON: begin
                    lcd_routine <= DISP_LINE1;
                end
                DISP_LINE1: begin
                    if (cnt_line == lcd_char)
                        lcd_routine <= DISP_LINE2;
                end
                DISP_LINE2: begin
                    if (cnt_line == lcd_char)
                        lcd_routine <= DELAY_2S;
                end
                DELAY_2S: begin
                    if (cnt_delay_2s == display_delay)
                        lcd_routine <= BRIGHTNESS_SET;
                end
                BRIGHTNESS_SET: begin
                    lcd_routine <= DELAY_2S;
                end
                default: begin
                    lcd_routine <= DELAY_20M;
                end
            endcase
        end
    end

    always @(posedge clk_d or posedge rst) begin
        if (rst) begin
            vfd_e <= 1'b0;
        end else begin
            case (lcd_routine)
                DELAY_20M: begin
                    vfd_e <= 1'b0;
                end
                FUNCTION_SET, ENTRY_MODE, DISP_ON, DISP_LINE1, DISP_LINE2: begin
                    if (cnt_clk >= 1 && cnt_clk <= cnt_clk_half)
                        vfd_e <= 1'b1;
                    else
                        vfd_e <= 1'b0;
                end
                DELAY_2S: begin
                    vfd_e <= 1'b0;
                end
                BRIGHTNESS_SET: begin
                    if (cnt_clk >= 1 && cnt_clk <= cnt_clk_half)
                        vfd_e <= 1'b1;
                    else
                        vfd_e <= 1'b0;
                end
                default: begin
                    vfd_e <= 1'b0;
                end
            endcase
        end
    end

    always @(posedge clk_d or posedge rst) begin
        if (rst) begin
            vfd_rs <= 1'b0;
        end else if (lcd_routine == DISP_LINE1 || lcd_routine == DISP_LINE2) begin
            if (cnt_line == 0)
                vfd_rs <= 1'b0;
            else
                vfd_rs <= 1'b1;
        end else begin
            vfd_rs <= 1'b0;
        end
    end

    always @(posedge clk_d or posedge rst) begin
        if (rst) begin
            cnt_brightness <= 2'b00;
        end else if (lcd_routine == BRIGHTNESS_SET) begin
            if (cnt_brightness == 2'b11)
                cnt_brightness <= 2'b00;
            else
                cnt_brightness <= cnt_brightness + 2'b01;
        end
    end

    always @(posedge clk_d or posedge rst) begin
        if (rst) begin
            vfd_data <= 8'b00000000;
        end else begin
            case (lcd_routine)
                DELAY_20M: begin
                    vfd_data <= 8'b00000000;
                end
                FUNCTION_SET: begin
                    vfd_data <= 8'b00111000;
                end
                ENTRY_MODE: begin
                    vfd_data <= 8'b00000110;
                end
                DISP_ON: begin
                    vfd_data <= 8'b00001100;
                end
                DISP_LINE1: begin
                    vfd_data <= reg_lcd_data1[cnt_line];
                end
                DISP_LINE2: begin
                    vfd_data <= reg_lcd_data2[cnt_line];
                end
                DELAY_2S: begin
                    vfd_data <= 8'b00000000;
                end
                BRIGHTNESS_SET: begin
                    vfd_data <= {6'b001110, cnt_brightness};
                end
                default: begin
                    vfd_data <= 8'b00000000;
                end
            endcase
        end
    end

endmodule
```
