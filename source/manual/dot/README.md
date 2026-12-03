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
# dot 프로젝트 MegaWizard 생성 가이드

분석 대상: `D:\github\HBE-Combo-III\source\altera\dot`

## 1. 분석 결과 요약

`dot` 프로젝트에서 Altera MegaWizard로 생성해야 하는 부분은 **`lpm_rom1` 한 개**입니다.

| 파일 | 역할 | MegaWizard 생성 여부 | 비고 |
|---|---|---:|---|
| `bitman.vhd` | 최상위(top) 엔티티. Dot Matrix 애니메이션 제어 | 아니오 | 직접 작성한 VHDL |
| `lpm_rom1.vhd` | 1024 x 14bit ROM 래퍼. 내부에서 `altsyncram` 사용 | **예** | `%LPM_ROM%` Wizard 파일 |
| `lpm_rom1.cmp` | `lpm_rom1` 컴포넌트 선언 | 예 | Wizard가 함께 생성 |
| `lpm_rom1.bsf` | Block Editor용 심볼 | 예 | Wizard가 함께 생성 |
| `dot.mif` | ROM 초기화 데이터 | 아니오 | Wizard 입력 파일로 필요 |
| `qmegawiz_errors_log.txt` | MegaWizard 실행 오류 로그 | 아니오 | `LPM_ROM` 미등록 오류 기록 |
| `bitman.qsf` | Quartus 프로젝트 설정 | 아니오 | 현재 `bitman.vhd`만 등록되어 있음 |

핵심 사항:

- `bitman.vhd`는 `lpm_rom1`을 컴포넌트로 선언하고 포트 매핑합니다.
- `lpm_rom1.vhd`는 Quartus 6.0에서 생성된 파일이며, 헤더에 `%LPM_ROM%`, 실제 모듈은 `altsyncram`으로 기록되어 있습니다.
- 따라서 새 Quartus에서 다시 만들 때는 **`LPM_ROM`이 아니라 `Memory Compiler > ROM: 1-PORT`** 를 선택해야 합니다.
- 현재 `bitman.qsf`에는 `lpm_rom1.vhd`가 등록되어 있지 않습니다. 재컴파일 전에 반드시 프로젝트에 추가해야 합니다.

## 2. MegaWizard에서 생성할 대상

| 항목 | 값 |
|---|---|
| Wizard 실행 메뉴 | `Tools > MegaWizard Plug-In Manager...` |
| 생성 방식 | `Create a new custom megafunction variation` |
| Plug-In 위치 | `Installed Plug-Ins > Memory Compiler > ROM: 1-PORT` |
| 원본 파일의 Megafunction 이름 | `LPM_ROM` (legacy 이름) |
| 실제 구현 Megafunction | `altsyncram` |
| 출력 언어 | `VHDL` |
| 출력 파일명 | `lpm_rom1.vhd` |
| 출력 경로 | `D:\github\HBE-Combo-III\source\altera\dot\lpm_rom1.vhd` |
| 대상 Device Family | `Cyclone II` |
| 대상 Device | `EP2C70F672C8` |
| Top-level Entity | `bitman` |

### 생성해야 하는 포트

| 포트 | 방향 | 폭 | 설명 |
|---|---|---:|---|
| `address` | input | 10 bit | ROM 주소 |
| `clock` | input | 1 bit | ROM 클록 |
| `q` | output | 14 bit | ROM 데이터 출력 |

### 생성 결과와 일치해야 하는 핵심 파라미터

| 파라미터 | 값 |
|---|---|
| `operation_mode` | `ROM` |
| `numwords_a` | `1024` |
| `width_a` | `14` |
| `widthad_a` | `10` |
| `width_byteena_a` | `1` |
| `clock_enable_input_a` | `BYPASS` |
| `clock_enable_output_a` | `BYPASS` |
| `outdata_aclr_a` | `NONE` |
| `outdata_reg_a` | `CLOCK0` |
| `init_file` | `dot.mif` |
| `intended_device_family` | `Cyclone II` |
| `lpm_hint` | `ENABLE_RUNTIME_MOD=NO` |
| `lpm_type` | `altsyncram` |

## 3. 생성 순서

아래 순서는 Quartus II 13.0 SP1 기준입니다. 6.0 계열에서는 메뉴 위치가 조금 다를 수 있지만 설정 항목 이름은 거의 같습니다.

### 0단계: 초기화 파일 확인

아래 파일이 먼저 있어야 합니다.

```text
D:\github\HBE-Combo-III\source\altera\dot\dot.mif
```

`dot.mif`의 주요 설정:

| 항목 | 값 |
|---|---|
| `WIDTH` | `14` |
| `DEPTH` | `600` |
| `ADDRESS_RADIX` | `UNS` |
| `DATA_RADIX` | `UNS` |

주의: ROM Wizard에서는 `1024` words로 설정하지만 `dot.mif`는 `600` words입니다. `600` 이후 주소는 0으로 채워지며, 실제 애니메이션 데이터는 주소 `0`부터 `397`까지 사용됩니다.

### 1단계: Quartus 프로젝트 열기

1. Quartus II를 실행합니다.
2. `File > Open Project...`를 선택합니다.
3. 아래 프로젝트 파일을 엽니다.

```text
D:\github\HBE-Combo-III\source\altera\dot\bitman.qpf
```

### 2단계: MegaWizard Plug-In Manager 실행

1. `Tools > MegaWizard Plug-In Manager...`를 선택합니다.
2. 첫 화면에서 `Create a new custom megafunction variation`을 선택합니다.
3. `Next`를 클릭합니다.

### 3단계: Megafunction 선택 및 출력 파일 지정

1. 왼쪽 트리에서 `Installed Plug-Ins > Memory Compiler > ROM: 1-PORT`를 선택합니다.
   - 구 버전에서 `LPM_ROM`으로 표시될 수 있습니다.
   - `LPM_ROM` 항목이 보이지 않으면 `ROM: 1-PORT`를 선택하면 됩니다.
2. 출력 언어로 `VHDL`을 선택합니다.
3. 출력 파일명에 아래 값을 입력합니다.

```text
lpm_rom1
```

4. 출력 경로가 아래와 같은지 확인합니다.

```text
D:\github\HBE-Combo-III\source\altera\dot\lpm_rom1.vhd
```

5. Device Family가 `Cyclone II`인지 확인합니다.
6. `Next`를 클릭합니다.

### 4단계: ROM 파라미터 설정

`Parameter Settings` 화면에서 아래 값을 설정합니다.

#### General

| 항목 | 설정값 |
|---|---|
| `q` output width | `14` bits |
| memory words | `1024` words |
| address width | `10` bits (자동 계산됨) |

#### Clocking

| 항목 | 설정값 |
|---|---|
| Clock mode | `Single clock` |
| Clock enable for input | 사용 안 함 (`BYPASS`) |
| Clock enable for output | 사용 안 함 (`BYPASS`) |
| Register `q` output | 사용 (`CLOCK0`) |

#### Regs / Clken / Aclr

| 항목 | 설정값 |
|---|---|
| Output clear (`aclr`) | `NONE` |
| Byte enable | 사용 안 함 |
| `width_byteena_a` | `1` |

#### Mem Init

| 항목 | 설정값 |
|---|---|
| Initialize memory content | 사용 |
| Memory initialization file | `dot.mif` |
| Allow In-System Memory Content Editor | 사용 안 함 (`ENABLE_RUNTIME_MOD=NO`) |

### 5단계: Wizard 완료

1. `Next`를 클릭합니다.
2. Summary 화면에서 생성 파일 목록을 확인합니다.
3. `Finish`를 클릭합니다.
4. 아래 파일이 생성되었는지 확인합니다.

```text
lpm_rom1.vhd
lpm_rom1.cmp
lpm_rom1.bsf
```

### 6단계: 생성 파일 확인

| 파일 | 필수 여부 | 설명 |
|---|---:|---|
| `lpm_rom1.vhd` | 필수 | 실제 합성에 사용되는 ROM 래퍼 |
| `lpm_rom1.cmp` | 권장 | 컴포넌트 선언. 프로젝트 컴파일에는 직접 사용되지 않음 |
| `lpm_rom1.bsf` | 선택 | Block Editor용 심볼 |
| `lpm_rom1.inc` | 없음 | 원본 생성 설정에서 `FALSE` |
| `lpm_rom1_inst.vhd` | 없음 | 원본 생성 설정에서 `FALSE` |

### 7단계: 프로젝트에 `lpm_rom1.vhd` 추가

현재 `bitman.qsf`에는 `bitman.vhd`만 등록되어 있습니다.

```text
set_global_assignment -name VHDL_FILE bitman.vhd
```

다음 중 한 방법으로 `lpm_rom1.vhd`를 추가합니다.

**방법 A: GUI 사용**

1. `Project > Add/Remove Files in Project...`를 선택합니다.
2. `lpm_rom1.vhd`를 추가합니다.
3. `OK`를 클릭합니다.

**방법 B: QSF 직접 수정**

`bitman.qsf`에 아래 줄을 추가합니다.

```text
set_global_assignment -name VHDL_FILE lpm_rom1.vhd
```

최종적으로 아래 두 줄이 모두 있어야 합니다.

```text
set_global_assignment -name VHDL_FILE bitman.vhd
set_global_assignment -name VHDL_FILE lpm_rom1.vhd
```

### 8단계: 컴파일 및 검증

1. `Processing > Start Compilation`을 실행합니다.
2. 컴파일 후 `Compilation Report > Fitter > Fitter RAM Summary`를 확인합니다.
3. 아래 항목이 보이면 정상입니다.

| 확인 항목 | 정상 예시 |
|---|---|
| RAM 이름 | `lpm_rom1:u0|altsyncram:altsyncram_component|...` |
| Type / Mode | `AUTO` / `ROM` |
| Clock Mode | `Single Clock` |
| Port A Depth / Width | `1024` / `14` |
| MIF | `dot.mif` |
| 사용 M4K | `2` |
| Total memory bits | `7168` |

참고: Fitter가 실제 구현 시 `Implementation Port A Depth`를 `512`로 표시할 수 있습니다. 이는 Quartus가 실제 사용 주소 범위와 0으로 채워진 상위 주소를 바탕으로 최적화한 결과이며, 논리 설정은 `1024` words가 맞습니다.

## 4. `bitman.vhd`와의 연결 관계

`bitman.vhd`에는 아래와 같은 컴포넌트 선언이 있습니다.

```vhdl
component lpm_rom1
port(
    address : in std_logic_vector(9 downto 0);
    clock : in std_logic;
    q : out std_logic_vector(13 downto 0)
);
end component;
```

실제 인스턴스는 아래와 같이 연결됩니다.

```vhdl
u0 : lpm_rom1
port map(
    address => address,
    clock => clk,
    q => data
);
```

따라서 새로 생성할 때 아래 이름이 바뀌면 `bitman.vhd`와 연결되지 않습니다.

| 항목 | 반드시 유지해야 하는 값 |
|---|---|
| Entity 이름 | `lpm_rom1` |
| 주소 포트 이름 | `address` |
| 주소 폭 | `9 downto 0` (10 bit) |
| 클록 포트 이름 | `clock` |
| 데이터 포트 이름 | `q` |
| 데이터 폭 | `13 downto 0` (14 bit) |

## 5. 생성 결과 VHDL의 핵심 형태

새로 생성된 `lpm_rom1.vhd`의 핵심 부분은 아래 형태와 같아야 합니다.

```vhdl
ENTITY lpm_rom1 IS
    PORT
    (
        address : IN STD_LOGIC_VECTOR (9 DOWNTO 0);
        clock   : IN STD_LOGIC;
        q       : OUT STD_LOGIC_VECTOR (13 DOWNTO 0)
    );
END lpm_rom1;

ARCHITECTURE SYN OF lpm_rom1 IS
    COMPONENT altsyncram
    GENERIC (
        clock_enable_input_a  : STRING;
        clock_enable_output_a : STRING;
        init_file             : STRING;
        intended_device_family: STRING;
        lpm_hint              : STRING;
        lpm_type              : STRING;
        numwords_a            : NATURAL;
        operation_mode        : STRING;
        outdata_aclr_a        : STRING;
        outdata_reg_a         : STRING;
        widthad_a             : NATURAL;
        width_a               : NATURAL;
        width_byteena_a       : NATURAL
    );
    PORT (
        clock0    : IN STD_LOGIC;
        address_a : IN STD_LOGIC_VECTOR (9 DOWNTO 0);
        q_a       : OUT STD_LOGIC_VECTOR (13 DOWNTO 0)
    );
    END COMPONENT;
BEGIN
    altsyncram_component : altsyncram
    GENERIC MAP (
        clock_enable_input_a  => "BYPASS",
        clock_enable_output_a => "BYPASS",
        init_file             => "dot.mif",
        intended_device_family=> "Cyclone II",
        lpm_hint              => "ENABLE_RUNTIME_MOD=NO",
        lpm_type              => "altsyncram",
        numwords_a            => 1024,
        operation_mode        => "ROM",
        outdata_aclr_a        => "NONE",
        outdata_reg_a         => "CLOCK0",
        widthad_a             => 10,
        width_a               => 14,
        width_byteena_a       => 1
    )
    PORT MAP (
        clock0    => clock,
        address_a => address,
        q_a       => sub_wire0
    );
END SYN;
```

새 버전에서 생성하면 내부 구현 이름이 `altsyncram_tt61:auto_generated`가 아닌 다른 접미사로 생성될 수 있습니다. 이는 정상이며 `bitman.vhd`와는 무관합니다.

## 6. `qmegawiz_errors_log.txt` 오류 해결

현재 로그에는 아래 오류가 반복 기록되어 있습니다.

```text
Megafunction LPM_ROM is not listed in any wizard.lst file
in the specified library path(s). Wizard launch aborted
```

원인:

- 기존 `lpm_rom1.vhd`가 아주 오래된 Quartus 6.0에서 생성된 `LPM_ROM` Wizard 파일이기 때문입니다.
- 최신 Quartus에서는 `LPM_ROM`이 독립 Wizard 항목으로 노출되지 않고 `Memory Compiler > ROM: 1-PORT`로 대체되었습니다.
- 따라서 오래된 파일을 `Edit existing megafunction`으로 열면 위 오류가 발생할 수 있습니다.

해결 방법:

1. 기존 `lpm_rom1.vhd`를 더블클릭하거나 `Edit existing megafunction`으로 열지 않습니다.
2. `MegaWizard Plug-In Manager`에서 새로 만들기(`Create a new custom megafunction variation`)를 선택합니다.
3. `Memory Compiler > ROM: 1-PORT`를 선택합니다.
4. 출력 파일명을 반드시 `lpm_rom1`로 지정합니다.
5. 기존 파일을 덮어쓸지 묻으면 덮어씁니다.
6. 생성 후 `bitman.qsf`에 `lpm_rom1.vhd`가 등록되어 있는지 확인합니다.

만약 기존 `lpm_rom1.vhd`를 그대로 사용할 경우:

- 이미 정상 생성된 파일이므로 직접 수정하지 않고 그대로 컴파일해도 됩니다.
- 단, `lpm_rom1.vhd`가 프로젝트 파일 목록에 반드시 포함되어야 합니다.
- `dot.mif`도 같은 폴더에 있어야 합니다.

## 7. 재생성 체크리스트

- [ ] `dot.mif`가 `D:\github\HBE-Combo-III\source\altera\dot`에 있는가?
- [ ] `dot.mif`의 `WIDTH=14`, `DEPTH=600`이 맞는가?
- [ ] Wizard에서 `ROM: 1-PORT`를 선택했는가?
- [ ] 출력 언어가 `VHDL`인가?
- [ ] 출력 파일명이 정확히 `lpm_rom1`인가?
- [ ] Device Family가 `Cyclone II`인가?
- [ ] `q` 폭이 `14` bit인가?
- [ ] memory words가 `1024`인가?
- [ ] `address` 폭이 `10` bit인가?
- [ ] Single clock, clock enable 없음, output register `CLOCK0`인가?
- [ ] `init_file`이 `dot.mif`인가?
- [ ] Entity 이름이 `lpm_rom1`인가?
- [ ] 포트 이름이 `address`, `clock`, `q`인가?
- [ ] `lpm_rom1.vhd`를 프로젝트에 추가했는가?
- [ ] `bitman.qsf`에 `set_global_assignment -name VHDL_FILE lpm_rom1.vhd`가 있는가?
- [ ] 컴파일 후 Fitter RAM Summary에서 `dot.mif`와 M4K 2개가 확인되는가?

## 8. 한눈에 보는 생성 순서

| 순서 | 할 일 | 정확한 이름/경로 |
|---:|---|---|
| 1 | Quartus에서 프로젝트 열기 | `bitman.qpf` |
| 2 | MegaWizard 실행 | `Tools > MegaWizard Plug-In Manager...` |
| 3 | 새 Wizard 생성 선택 | `Create a new custom megafunction variation` |
| 4 | Megafunction 선택 | `Memory Compiler > ROM: 1-PORT` |
| 5 | 언어 선택 | `VHDL` |
| 6 | 출력 파일 지정 | `lpm_rom1` / `...\dot\lpm_rom1.vhd` |
| 7 | Device Family 확인 | `Cyclone II` |
| 8 | 데이터 폭/깊이 설정 | `14` bits / `1024` words |
| 9 | 클록 설정 | `Single clock`, `BYPASS`, `CLOCK0` |
| 10 | 초기화 파일 지정 | `dot.mif` |
| 11 | Wizard 완료 | `Finish` |
| 12 | 프로젝트에 파일 추가 | `Project > Add/Remove Files in Project...` |
| 13 | QSF 확인 | `set_global_assignment -name VHDL_FILE lpm_rom1.vhd` |
| 14 | 컴파일 및 검증 | `Processing > Start Compilation` |


---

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
