# DOT Matrix

## PIN MAP

```
set_location_assignment PIN_C21 -to dot_d[12]
set_location_assignment PIN_C23 -to dot_scan[2]
set_location_assignment PIN_B23 -to dot_scan[9]
set_location_assignment PIN_D17 -to dot_d[4]
set_location_assignment PIN_L20 -to dot_d[9]
set_location_assignment PIN_D3 -to ~nCSO~
set_location_assignment PIN_B21 -to dot_scan[5]
set_location_assignment PIN_K21 -to dot_scan[0]
set_location_assignment PIN_M20 -to dot_d[1]
set_location_assignment PIN_V4 -to reset
set_location_assignment PIN_L19 -to dot_d[6]
set_location_assignment PIN_K24 -to dot_scan[7]
set_location_assignment PIN_E3 -to ~ASDO~
set_location_assignment PIN_C19 -to dot_d[11]
set_location_assignment PIN_M21 -to dot_d[2]
set_location_assignment PIN_K22 -to dot_scan[3]
set_location_assignment PIN_D18 -to dot_d[7]
set_location_assignment PIN_K25 -to dot_scan[8]
set_location_assignment PIN_AE24 -to ~LVDS195p/nCEO~
set_location_assignment PIN_D16 -to dot_d[3]
set_location_assignment PIN_C17 -to dot_d[8]
set_location_assignment PIN_B22 -to dot_scan[6]
set_location_assignment PIN_L23 -to dot_d[13]
set_location_assignment PIN_C22 -to dot_scan[1]
set_location_assignment PIN_D15 -to dot_d[0]
set_location_assignment PIN_K26 -to dot_d[5]
set_location_assignment PIN_L21 -to dot_d[10]
set_location_assignment PIN_K23 -to dot_scan[4]
set_location_assignment PIN_N2 -to clk_50MHz
```

## VHDL 

```vhdl

-- Dot_matirx animation : Bit man
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

-- input, output port
entity bitman is
port(
	clk_50MHz : in std_logic;			-- 1MHz
	reset : in std_logic;
	dot_d : out std_logic_vector(13 downto 0);
	dot_scan : out std_logic_vector(9 downto 0));
--	stand : in std_logic;
--	jump : in std_logic;
--	move_left : in std_logic;
--	move_right : in std_logic;
--	use_one : in std_logic;
--	use_two : in std_logic
end bitman;

architecture mush of bitman is

-- connect rom file
signal address : std_logic_vector(9 downto 0);
signal data : std_logic_vector(13 downto 0);

-- address control signal
signal cnt_a : integer range 9 downto 0;
signal cnt_b : integer range 9 downto 0;
signal cnt_c : integer range 9 downto 0;
signal cnt_sum : integer range 599 downto 0;
signal cnt_rem : integer range 9 downto 0;

-- state enable signal
signal stand_en : std_logic;
signal jump_en : std_logic;
signal move_left_en : std_logic;
signal move_right_en : std_logic;
signal use_one_en : std_logic;
signal use_two_en : std_logic;

signal clk_cnt 	: integer range 0 to 24999;
signal clk		: std_logic;


signal delay_cnt	: integer range 0 to 2999;

type en_state1 is(stand, jump, move_left, move_right);
signal en_state : en_state1;

-- component rom file
component lpm_rom1
port(
	address : in std_logic_vector(9 downto 0);
	clock : in std_logic;
	q : out std_logic_vector(13 downto 0)
);
end component;

begin

-- port map rom file
u0 : lpm_rom1
port map(
	address => address,
	clock => clk,
	q => data
);

process(clk_50MHz)
begin
if clk_50MHz'event and clk_50MHz = '1' then
	if clk_cnt = 24999 then
		clk <= not clk;
		clk_cnt <= 0;
	else
		clk <= clk;
		clk_cnt <= clk_cnt + 1;
	end if;
end if;
end process;

process(clk)
begin
if reset = '1' then
	en_state <= stand;
elsif clk'event and clk = '1' then
	if delay_cnt = 2999 then
		case en_state is
			when stand => en_state <= jump;
			when jump => en_state <= move_left;
			when move_left => en_state <= move_right;
			when move_right => en_state <= stand;
			when others => en_state <= stand;
		end case;
		delay_cnt <= 0;
	else
		delay_cnt <= delay_cnt + 1;
	end if;
end if;
end process;

process(clk)
begin
if reset = '1' then
	stand_en <= '0';
	jump_en <= '0';
	move_left_en <= '0';
	move_right_en <= '0';
	use_one_en <= '0';
	use_two_en <= '0';
elsif clk'event and clk = '1' then
	case en_state is
		when stand => 
			stand_en <= '1';
			jump_en <= '0';
			move_left_en <= '0';
			move_right_en <= '0';
			use_one_en <= '0';
			use_two_en <= '0';
		when jump =>
			stand_en <= '0';
			jump_en <= '1';
			move_left_en <= '0';
			move_right_en <= '0';
			use_one_en <= '0';
			use_two_en <= '0';
		when move_left =>
			stand_en <= '0';
			jump_en <= '0';
			move_left_en <= '1';
			move_right_en <= '0';
			use_one_en <= '0';
			use_two_en <= '0';
		when move_right =>
			stand_en <= '0';
			jump_en <= '0';
			move_left_en <= '0';
			move_right_en <= '1';
			use_one_en <= '0';
			use_two_en <= '0';
	end case;
end if;
end process;

		
-- count one
process(clk)
begin
	if reset = '1' then
		cnt_a <= 0;
	elsif clk'event and clk = '1' then
		if cnt_a = 9 then
			cnt_a <= 0;
		else
			cnt_a <= cnt_a + 1;
		end if;
	end if;
end process;


-- count ten
process(clk)
begin
	if reset = '1' then
		cnt_b <= 0;
	elsif clk'event and clk = '1' then
		if cnt_a = 9 then
			if cnt_b = 9 then
				cnt_b <= 0;
			else
				cnt_b <= cnt_b + 1;
			end if;
		else
			cnt_b <= cnt_b;
		end if;
	end if;
end process;


-- count hundred
process(clk)
begin
	if reset = '1' then
		cnt_c <= 0;
	elsif clk'event and clk = '1' then
		if cnt_a = 9 and cnt_b = 9 then
			if cnt_c = 9 then
				cnt_c <= 0;
			else
				cnt_c <= cnt_c + 1;
			end if;
		else
			cnt_c <= cnt_c;
		end if;
	end if;
end process;

-- address control
process(clk)
begin
	if reset = '1' then
		cnt_sum <= 0;
	elsif clk'event and clk = '1' then
		if stand_en = '1' then
			cnt_sum <= cnt_c * 10 + cnt_a;
		elsif jump_en = '1' then
			cnt_sum <= cnt_c * 10 + cnt_a + 100;
		elsif move_left_en = '1' then
			cnt_sum <= cnt_c * 10 + cnt_a + 200;
		elsif move_right_en = '1' then
			cnt_sum <= cnt_c * 10 + cnt_a + 300;
		elsif use_one_en = '1' then
			cnt_sum <= cnt_c * 10 + cnt_a + 400;	-- User can application.
		elsif use_two_en = '1' then
			cnt_sum <= cnt_c * 10 + cnt_a + 500;	-- User can application.
		else
			cnt_sum <= cnt_c * 10 + cnt_a;
		end if;
	end if;
end process;

-- disply, conversion
process(clk)
begin
	if clk'event and clk = '1' then
		address <= conv_std_logic_vector(cnt_sum, 10);
		cnt_rem <= (cnt_sum rem 10) - 2;
		
		if cnt_rem = 0 then
			cnt_rem <= 9;
		end if;

		case cnt_rem is
			when 0 =>
				dot_d <= data;
				dot_scan <= "0000000001";
			when 1 =>
				dot_d <= data;
				dot_scan <= "0000000010";
			when 2 =>
				dot_d <= data;
				dot_scan <= "0000000100";
			when 3 =>
				dot_d <= data;
				dot_scan <= "0000001000";
			when 4 =>
				dot_d <= data;
				dot_scan <= "0000010000";
			when 5 =>
				dot_d <= data;
				dot_scan <= "0000100000";
			when 6 =>
				dot_d <= data;
				dot_scan <= "0001000000";
			when 7 =>
				dot_d <= data;
				dot_scan <= "0010000000";
			when 8 =>
				dot_d <= data;
				dot_scan <= "0100000000";
			when 9 =>
				dot_d <= data;
				dot_scan <= "1000000000";
		end case;
	end if;
end process;

end mush;
```


## Verilog

```verilog
module bitman(
    input             clk_50MHz,
    input             reset,
    output reg [13:0] dot_d,
    output reg [9:0]  dot_scan
);

    reg  [9:0]  address;
    wire [13:0] data;

    reg  [3:0]  cnt_a;
    reg  [3:0]  cnt_b;
    reg  [3:0]  cnt_c;
    reg  [9:0]  cnt_sum;
    integer     cnt_rem;

    reg stand_en, jump_en, move_left_en, move_right_en, use_one_en, use_two_en;

    reg [14:0] clk_cnt;
    reg        clk;
    reg [11:0] delay_cnt;

    localparam STAND      = 2'd0;
    localparam JUMP       = 2'd1;
    localparam MOVE_LEFT  = 2'd2;
    localparam MOVE_RIGHT = 2'd3;

    reg [1:0] en_state;

    lpm_rom1 u0 (
        .address(address),
        .clock(clk),
        .q(data)
    );

    always @(posedge clk_50MHz) begin
        if (clk_cnt == 24999) begin
            clk     <= ~clk;
            clk_cnt <= 0;
        end else begin
            clk     <= clk;
            clk_cnt <= clk_cnt + 1;
        end
    end

    always @(posedge clk) begin
        if (reset)
            en_state <= STAND;
        else if (delay_cnt == 2999) begin
            case (en_state)
                STAND:      en_state <= JUMP;
                JUMP:       en_state <= MOVE_LEFT;
                MOVE_LEFT:  en_state <= MOVE_RIGHT;
                MOVE_RIGHT: en_state <= STAND;
                default:    en_state <= STAND;
            endcase
            delay_cnt <= 0;
        end else begin
            delay_cnt <= delay_cnt + 1;
        end
    end

    always @(posedge clk) begin
        if (reset) begin
            stand_en      <= 0;
            jump_en       <= 0;
            move_left_en  <= 0;
            move_right_en <= 0;
            use_one_en    <= 0;
            use_two_en    <= 0;
        end else begin
            case (en_state)
                STAND: begin
                    stand_en      <= 1;
                    jump_en       <= 0;
                    move_left_en  <= 0;
                    move_right_en <= 0;
                    use_one_en    <= 0;
                    use_two_en    <= 0;
                end
                JUMP: begin
                    stand_en      <= 0;
                    jump_en       <= 1;
                    move_left_en  <= 0;
                    move_right_en <= 0;
                    use_one_en    <= 0;
                    use_two_en    <= 0;
                end
                MOVE_LEFT: begin
                    stand_en      <= 0;
                    jump_en       <= 0;
                    move_left_en  <= 1;
                    move_right_en <= 0;
                    use_one_en    <= 0;
                    use_two_en    <= 0;
                end
                MOVE_RIGHT: begin
                    stand_en      <= 0;
                    jump_en       <= 0;
                    move_left_en  <= 0;
                    move_right_en <= 1;
                    use_one_en    <= 0;
                    use_two_en    <= 0;
                end
                default: begin
                    stand_en      <= 0;
                    jump_en       <= 0;
                    move_left_en  <= 0;
                    move_right_en <= 0;
                    use_one_en    <= 0;
                    use_two_en    <= 0;
                end
            endcase
        end
    end

    always @(posedge clk) begin
        if (reset)
            cnt_a <= 0;
        else if (cnt_a == 9)
            cnt_a <= 0;
        else
            cnt_a <= cnt_a + 1;
    end

    always @(posedge clk) begin
        if (reset)
            cnt_b <= 0;
        else if (cnt_a == 9) begin
            if (cnt_b == 9)
                cnt_b <= 0;
            else
                cnt_b <= cnt_b + 1;
        end else
            cnt_b <= cnt_b;
    end

    always @(posedge clk) begin
        if (reset)
            cnt_c <= 0;
        else if (cnt_a == 9 && cnt_b == 9) begin
            if (cnt_c == 9)
                cnt_c <= 0;
            else
                cnt_c <= cnt_c + 1;
        end else
            cnt_c <= cnt_c;
    end

    always @(posedge clk) begin
        if (reset)
            cnt_sum <= 0;
        else if (stand_en)
            cnt_sum <= cnt_c * 10 + cnt_a;
        else if (jump_en)
            cnt_sum <= cnt_c * 10 + cnt_a + 100;
        else if (move_left_en)
            cnt_sum <= cnt_c * 10 + cnt_a + 200;
        else if (move_right_en)
            cnt_sum <= cnt_c * 10 + cnt_a + 300;
        else if (use_one_en)
            cnt_sum <= cnt_c * 10 + cnt_a + 400;
        else if (use_two_en)
            cnt_sum <= cnt_c * 10 + cnt_a + 500;
        else
            cnt_sum <= cnt_c * 10 + cnt_a;
    end

    always @(posedge clk) begin
        address <= cnt_sum;
        cnt_rem <= (cnt_sum % 10) - 2;
        if (cnt_rem == 0)
            cnt_rem <= 9;

        case (cnt_rem)
            0: begin dot_d <= data; dot_scan <= 10'b0000000001; end
            1: begin dot_d <= data; dot_scan <= 10'b0000000010; end
            2: begin dot_d <= data; dot_scan <= 10'b0000000100; end
            3: begin dot_d <= data; dot_scan <= 10'b0000001000; end
            4: begin dot_d <= data; dot_scan <= 10'b0000010000; end
            5: begin dot_d <= data; dot_scan <= 10'b0000100000; end
            6: begin dot_d <= data; dot_scan <= 10'b0001000000; end
            7: begin dot_d <= data; dot_scan <= 10'b0010000000; end
            8: begin dot_d <= data; dot_scan <= 10'b0100000000; end
            9: begin dot_d <= data; dot_scan <= 10'b1000000000; end
        endcase
    end

endmodule
```
