# Motor

## PIN MAP

```
set_location_assignment PIN_N2 -to clk
set_location_assignment PIN_AA26 -to sensor
set_location_assignment PIN_AA23 -to motor_data[0]
set_location_assignment PIN_Y26 -to motor_data[1]
set_location_assignment PIN_AB24 -to motor_data[2]
set_location_assignment PIN_AB23 -to motor_data[3]
```

## VHDL

```vhdl
library ieee;
use ieee.std_logic_1164.all;

entity motor_demo is
port(
	clk		: in std_logic;
	sensor	: in std_logic;
	
	motor_data : out std_logic_vector(3 downto 0));
end motor_demo;

architecture hb of motor_demo is

signal mode		: integer range 0 to 1;
signal m_cnt 	: integer range 0 to 3;
signal s_cnt	: integer range 0 to 19;
signal clk_div	: std_logic;

begin


process(clk)
variable cnt : integer range 0 to 9999999;
variable clk_d : std_logic;
begin
if clk'event and clk = '1' then
	if cnt = 9999999 then
		cnt := 0;
		clk_d := not clk_d;
	else
		cnt := cnt + 1;
		clk_d := clk_d;
	end if;
	clk_div <= clk_d;
end if;
end process;


process(clk_div)
begin
if clk_div'event and clk_div = '1' then
	if mode = 0 then
		case m_cnt is
			when 0 => motor_data <= "0011";
			when 1 => motor_data <= "1001";
			when 2 => motor_data <= "1100";
			when 3 => motor_data <= "0110";
			when others => motor_data <= "0011";
		end case;
	elsif mode = 1 then
		case m_cnt is
			when 0 => motor_data <= "0011";
			when 1 => motor_data <= "0110";
			when 2 => motor_data <= "1100";
			when 3 => motor_data <= "1001";
			when others => motor_data <= "0011";
		end case;
	end if;
	m_cnt <= m_cnt + 1;
end if;
end process;

process(sensor)
begin
if sensor'event and sensor = '1' then
	if s_cnt = 19 then
		mode <= mode + 1;
		s_cnt <= 0;
	else
		s_cnt <= s_cnt + 1;
	end if;
end if;
end process;
end hb;
```


## Verilog

```verilog
// CH3_STEP.V

module CH3_STEP(RESETN, CLK, STEP_A, STEP_B, STEP_AN, STEP_BN);
    input  RESETN, CLK;
    output STEP_A, STEP_B;
    output STEP_AN, STEP_BN;

    reg [3:0] BUFF;
    integer CNT;

    always @(posedge CLK) begin
        if (~RESETN) begin
            BUFF = 4'b0000;
            CNT = 0;
        end
        else begin
            if (CNT >= 3)
                CNT = 0;
            else
                CNT = CNT + 1;

            case (CNT)
                0 : BUFF = 4'b1100;
                1 : BUFF = 4'b0110;
                2 : BUFF = 4'b0011;
                3 : BUFF = 4'b1001;
                default : BUFF = 4'b0000;
            endcase
        end
    end

    assign STEP_A  = BUFF[3];
    assign STEP_B  = BUFF[2];
    assign STEP_AN = BUFF[1];
    assign STEP_BN = BUFF[0];

endmodule
```

* 역방향

```verilog
//            case (CNT)
//                0 : BUFF = 4'b1100;
//                1 : BUFF = 4'b0110;
//                2 : BUFF = 4'b0011;
//                3 : BUFF = 4'b1001;
//                default : BUFF = 4'b0000;
//            endcase
            case (CNT)
                0 : BUFF = 4'b1100;
                1 : BUFF = 4'b1001;
                2 : BUFF = 4'b0011;
                3 : BUFF = 4'b0110;
                default : BUFF = 4'b0000;
            endcase
```


```verilog
// CH3_STEP_EX.V

module CH3_STEP_EX(RESETN, CLK, SENSE, STEP_A, STEP_B, STEP_AN, STEP_BN);
    input       RESETN, CLK, SENSE;
    output      STEP_A, STEP_B;
    output      STEP_AN, STEP_BN;

    reg [3:0]   BUFF;
    integer     CNT;
    integer     CNT_SENSE;
    reg         DIRECTION;

    always @(posedge SENSE) begin
        if (~RESETN) begin
            CNT_SENSE = 0;
            DIRECTION = 1'b0;
        end
        else begin
            if (CNT_SENSE >= 9) begin
                CNT_SENSE = 0;
                DIRECTION = ~DIRECTION;
            end
            else
                CNT_SENSE = CNT_SENSE + 1;
        end
    end

    always @(posedge CLK) begin
        if (~RESETN) begin
            BUFF = 4'b0000;
            CNT = 0;
        end
        else begin
            if (CNT >= 3)
                CNT = 0;
            else
                CNT = CNT + 1;

            if (DIRECTION) begin
                case (CNT)
                    0 : BUFF = 4'b1100;
                    1 : BUFF = 4'b0110;
                    2 : BUFF = 4'b0011;
                    3 : BUFF = 4'b1001;
                    default : BUFF = 4'b0000;
                endcase
            end
            else begin
                case (CNT)
                    0 : BUFF = 4'b1001;
                    1 : BUFF = 4'b0011;
                    2 : BUFF = 4'b0110;
                    3 : BUFF = 4'b1100;
                    default : BUFF = 4'b0000;
                endcase
            end
        end
    end

    assign STEP_A  = BUFF[3];
    assign STEP_B  = BUFF[2];
    assign STEP_AN = BUFF[1];
    assign STEP_BN = BUFF[0];

endmodule
```

* 부드럽 : 500Hz

```verilog
    always @(posedge CLK) begin
        if (~RESETN) begin
            BUFF = 4'b0000;
            CNT  = 0;
        end
        else begin
            CNT = (CNT >= 7) ? 0 : CNT + 1;

            case (CNT)
                0 : BUFF = 4'b1100;   // A+B
                1 : BUFF = 4'b0100;   // B
                2 : BUFF = 4'b0110;   // B+AN
                3 : BUFF = 4'b0010;   // AN
                4 : BUFF = 4'b0011;   // AN+BN
                5 : BUFF = 4'b0001;   // BN
                6 : BUFF = 4'b1001;   // BN+A
                7 : BUFF = 4'b1000;   // A
                default : BUFF = 4'b0000;
            endcase
        end
    end
```

* 스위치 1번으로 방향 바꾸기..

```verilog
// CH3_STEP.V - 하프스텝, 버튼으로 정/역방향 토글

module CH3_STEP(RESETN, CLK, KEY_DIR, STEP_A, STEP_B, STEP_AN, STEP_BN);
    input  RESETN, CLK;
    input  KEY_DIR;                    // 방향 전환 버튼 (눌렀을 때 1 이라고 가정)
    output STEP_A, STEP_B, STEP_AN, STEP_BN;

    reg [3:0] BUFF;
    reg [2:0] CNT;
    reg       DIR;                     // 0 = 정방향, 1 = 역방향
    reg       K0, K1, K2;              // 버튼 동기화 + 에지 검출용

    // 다음 CNT : 방향에 따라 증가 / 감소
    wire [2:0] CNT_FWD = (CNT >= 3'd7) ? 3'd0 : CNT + 3'd1;
    wire [2:0] CNT_REV = (CNT == 3'd0) ? 3'd7 : CNT - 3'd1;
    wire [2:0] NCNT    = DIR ? CNT_REV : CNT_FWD;

    // 다음 출력 패턴 (하프스텝 테이블)
    reg [3:0] BUFF_N;
    always @(NCNT) begin
        case (NCNT)
            3'd0 : BUFF_N = 4'b1100;   // A+B
            3'd1 : BUFF_N = 4'b0100;   // B
            3'd2 : BUFF_N = 4'b0110;   // B+AN
            3'd3 : BUFF_N = 4'b0010;   // AN
            3'd4 : BUFF_N = 4'b0011;   // AN+BN
            3'd5 : BUFF_N = 4'b0001;   // BN
            3'd6 : BUFF_N = 4'b1001;   // BN+A
            3'd7 : BUFF_N = 4'b1000;   // A
            default : BUFF_N = 4'b0000;
        endcase
    end

    always @(posedge CLK) begin
        if (~RESETN) begin
            K0 <= 1'b0;  K1 <= 1'b0;  K2 <= 1'b0;
            DIR  <= 1'b0;
            CNT  <= 3'd0;
            BUFF <= 4'b0000;
        end
        else begin
            // 버튼 동기화
            K0 <= KEY_DIR;
            K1 <= K0;
            K2 <= K1;

            // 버튼을 누르는 순간(상승 에지) 방향 토글
            if (K1 & ~K2)
                DIR <= ~DIR;

            CNT  <= NCNT;
            BUFF <= BUFF_N;
        end
    end

    assign STEP_A  = BUFF[3];
    assign STEP_B  = BUFF[2];
    assign STEP_AN = BUFF[1];
    assign STEP_BN = BUFF[0];

endmodule
```
