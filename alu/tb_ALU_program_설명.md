# tb_ALU_program 테스트벤치 차근차근 이해하기

이 코드는 **ALU(`CH2_ALU`)를 검사하는 테스트벤치**입니다. 그런데 단순히 입력값을 몇 개 넣고 끝내는 방식이 아니라, **아주 작은 CPU처럼 "프로그램(hex 파일)"을 읽어서 한 줄씩 실행**하는 구조입니다.

> 한 줄 요약: `alu_program.hex`에서 명령어를 하나씩 꺼내(Fetch) → 해석해서 실행(Execute) → ALU 결과를 레지스터에 저장(Latch) → 다음 명령어로 이동(Next). 마지막에 `HALT`를 만나면 `R2`가 10인지 확인해서 PASS/FAIL을 출력합니다.

---

## 1. 전체 그림

```
 alu_program.hex ──► prog[0..4]  (명령어 메모리, 16비트 × 5개)
                         │
                         ▼
                  [ 상태 머신 ]  FETCH → EXEC → (LATCH) → NEXT → FETCH ...
                         │
        ┌────────────────┼─────────────────┐
        ▼                ▼                 ▼
   regs[0..3]      SEL/CARRYIN/A/B      $display 로그
 (4비트 레지스터 4개)   ──► CH2_ALU ──► Z    + PASS/FAIL 판정
```

---

## 2. 선언부 (맨 위)

### 2-1. 타임스케일

```verilog
`timescale 1ns/1ps
```

- 시뮬레이션의 `#1`이 **1ns**라는 뜻, 시간 정밀도는 **1ps**입니다.

### 2-2. 상태(state) 이름 붙이기

```verilog
localparam FETCH = 2'd0;
localparam EXEC  = 2'd1;
localparam LATCH = 2'd2;
localparam NEXT  = 2'd3;
```

- `localparam`은 **이름 붙은 상수**입니다. 숫자 0,1,2,3 대신 읽기 쉬운 이름을 쓰려는 것입니다.
- 상태가 4개이므로 2비트(`2'd0` ~ `2'd3`)면 충분합니다.

| 상태 | 하는 일 |
|------|---------|
| `FETCH` | 명령어 메모리에서 명령어를 가져온다 |
| `EXEC`  | 명령어를 해석해서 실행한다 |
| `LATCH` | ALU 결과(Z)를 레지스터에 저장한다 |
| `NEXT`  | 프로그램 카운터(pc)를 1 증가시킨다 |

### 2-3. 신호(변수)들

```verilog
reg        clk = 1'b0;      // 클럭, 처음엔 0
reg  [4:0] SEL;             // ALU 연산 선택 (5비트)
reg        CARRYIN;         // ALU 캐리 입력
reg  [3:0] alu_a, alu_b;    // ALU 입력 A, B (4비트)
wire [3:0] Z;               // ALU 출력 (ALU가 만들어 주는 값이라 wire)

reg  [15:0] prog [0:4];     // 명령어 메모리: 16비트짜리 5칸
reg  [3:0]  regs [0:3];     // 레지스터 파일: 4비트짜리 4칸 (R0~R3)
reg  [15:0] instr;          // 현재 실행 중인 명령어
reg  [1:0]  state = FETCH;  // 현재 상태
integer     pc = 0;         // 프로그램 카운터 (지금 몇 번째 명령어인가)
```

**`reg`와 `wire`의 차이 (초심자 포인트)**
- `reg`: 테스트벤치(우리 코드)가 **값을 직접 넣는** 신호
- `wire`: 다른 모듈(여기서는 ALU)이 **값을 만들어 주는** 신호 → `Z`

**배열 읽는 법**
- `regs [0:3]`은 "4비트짜리 방이 4개". `regs[2]`는 2번 방(= R2)입니다.
- `prog [0:4]`는 "16비트짜리 방이 5개". `prog[pc]`는 pc번째 명령어입니다.

---

## 3. ALU 연결 (인스턴스)

```verilog
CH2_ALU dut (
    .SEL(SEL),
    .CARRYIN(CARRYIN),
    .A(alu_a),
    .B(alu_b),
    .Z(Z)
);
```

- `dut`는 **Device Under Test(검사 대상)** 의 약자로, 인스턴스 이름입니다.
- `.포트이름(연결할 신호)` 형식입니다. ALU의 `A` 포트에는 테스트벤치의 `alu_a`를 연결한다는 뜻입니다.
- ALU는 **조합회로**라서, 입력(SEL, A, B, CARRYIN)이 바뀌면 `Z`가 바로 따라 바뀝니다.

---

## 4. 클럭 만들기

```verilog
always #5 clk = ~clk;
```

- 5ns마다 `clk`를 뒤집습니다 → **주기 10ns (100MHz)** 클럭입니다.
- 0 → 1 → 0 → 1 ... 이 반복되며, `1`로 올라가는 순간이 `posedge clk`입니다.

---

## 5. 초기화 블록

```verilog
initial begin
    $readmemh("alu_program.hex", prog);
    regs[0] = 4'd0;
    regs[1] = 4'd0;
    regs[2] = 4'd0;
    regs[3] = 4'd0;
    SEL     = 5'b00000;
    CARRYIN = 1'b0;
    alu_a   = 4'd0;
    alu_b   = 4'd0;
end
```

- `initial`은 시뮬레이션 **시작 시 딱 한 번** 실행됩니다.
- `$readmemh("파일", 배열)`: 16진수(hex)로 적힌 텍스트 파일을 읽어 `prog`에 채웁니다.
  - ⚠️ `alu_program.hex`는 **시뮬레이터를 실행하는 폴더**에 있어야 합니다. 없으면 `prog`가 `x`로 남습니다.
  - ⚠️ `prog`가 5칸이므로 hex 파일의 명령어는 **최대 5개**여야 합니다.
- 레지스터와 ALU 입력을 모두 0으로 깔끔하게 시작시킵니다.

---

## 6. 명령어 형식 (가장 중요!)

이 코드는 명령어를 **16비트**로 정의해 사용합니다. 코드를 거꾸로 읽어 정리하면 다음과 같습니다.

### 맨 위 2비트 `instr[15:14]` = 명령어 종류(opcode)

| `instr[15:14]` | 명령어 | 의미 |
|:---:|:---:|---|
| `2'b01` | **LOADI** | 레지스터에 상수 값을 바로 넣기 |
| `2'b10` | **HALT** | 프로그램 종료 + 결과 검사 |
| `2'b00` | **ALU 연산** | ALU로 계산해서 레지스터에 저장 |
| `2'b11` | (없음) | 아무 것도 안 하고 다음으로 |

### LOADI 형식

```
 15 14 | 13 ... 8 | 7  6 | 5 4 | 3 2 1 0
 0  1  |  (안 씀) | dest |(안씀)|  상수값
```

- `instr[7:6]` = 값을 저장할 **목적지 레지스터 번호**
- `instr[3:0]` = 넣을 **4비트 상수**

### ALU 연산 형식

```
 15 14 | 13 12 11 10 9 | 8   | 7  6 | 5  4 | 3  2 | 1 0
 0  0  |      SEL      | Cin | dest |  srcA | srcB |(안씀)
```

- `instr[13:9]` = ALU 연산 선택(SEL)
- `instr[8]` = 캐리 입력
- `instr[7:6]` = 결과를 저장할 레지스터
- `instr[5:4]` = A 입력으로 쓸 레지스터
- `instr[3:2]` = B 입력으로 쓸 레지스터

### 예시: 3 + 7 = 10 을 하는 프로그램 (참고용)

| PC | 하고 싶은 일 | 비트 구성 | hex |
|---|---|---|---|
| 0 | `R0 = 3` (LOADI) | `01 000000 00 00 0011` | `4003` |
| 1 | `R1 = 7` (LOADI) | `01 000000 01 00 0111` | `4047` |
| 2 | `R2 = R0 op R1` (ALU) | `00 [SEL] [Cin] 10 00 01 00` | `0084` (SEL=0, Cin=0일 때) |
| 3 | HALT | `10 ...` | `8000` |

> ⚠️ 위 `0084`는 SEL=00000, Cin=0인 경우의 값입니다. 실제로 "덧셈"을 고르는 SEL 값은 `CH2_ALU`의 설계(보드 실습서의 기능표)에 따라 다르므로, 그에 맞게 `instr[13:9]` 부분을 바꿔 넣어야 합니다.

---

## 7. 핵심: 상태 머신 (`always @(posedge clk)`)

```verilog
always @(posedge clk) begin
    case (state)
        ...
    endcase
end
```

- **클럭이 올라갈 때마다** 현재 `state`에 맞는 동작을 한 번 합니다.
- 한 명령어는 여러 클럭에 걸쳐 처리됩니다.

### 7-1. `<=` 와 `=` 의 차이 (꼭 알아두기)

| 기호 | 이름 | 값이 바뀌는 시점 |
|---|---|---|
| `<=` | non-blocking | **이번 클럭이 끝난 뒤** (다음 클럭부터 새 값이 보임) |
| `=` | blocking | 그 줄에서 **즉시** |

클럭에 동기화된 회로(`always @(posedge clk)`)에서는 `<=`를 쓰는 게 기본 규칙입니다. 이 코드에서 **"한 클럭 늦게 반영된다"** 는 점이 상태 설계의 이유가 됩니다.

### 7-2. FETCH 상태 — 명령어 가져오기

```verilog
FETCH: begin
    instr <= prog[pc];
    state <= EXEC;
end
```

- 현재 pc 위치의 명령어를 `instr`에 담고, 다음 상태를 `EXEC`로 정합니다.
- `instr`는 `<=`이므로 **다음 클럭(EXEC)에서** 사용할 수 있습니다.

### 7-3. EXEC 상태 — 명령어 해석하고 실행

```verilog
EXEC: begin
    case (instr[15:14])
```

`instr`의 맨 위 2비트를 보고 갈래를 나눕니다.

**(1) LOADI (`2'b01`)**

```verilog
2'b01: begin
    $display("PC=%0d LOADI R%0d = %0d", pc, instr[7:6], instr[3:0]);
    regs[instr[7:6]] <= instr[3:0];
    state <= NEXT;
end
```

- 로그를 출력하고, 목적지 레지스터에 상수를 저장합니다.
- ALU를 쓰지 않으므로 `LATCH`를 건너뛰고 바로 `NEXT`로 갑니다.

**(2) HALT (`2'b10`)**

```verilog
2'b10: begin
    $display("PC=%0d HALT", pc);
    $display("FINAL a=%0d b=%0d result=%0d", regs[0], regs[1], regs[2]);
    if (regs[2] === 4'd10)
        $display("PASS: result = 10");
    else
        $display("FAIL: expected 10, got %0d", regs[2]);
    $finish;
end
```

- 최종 값(R0=a, R1=b, R2=result)을 출력합니다.
- `R2`가 10이면 **PASS**, 아니면 **FAIL**을 출력합니다.
- `===`는 `x`/`z`(모르는 값)까지 엄격하게 비교하는 연산자입니다. 결과가 `x`인 경우를 PASS로 착각하지 않게 해 줍니다.
- `$finish`로 시뮬레이션을 끝냅니다.

**(3) ALU 연산 (`2'b00`)**

```verilog
2'b00: begin
    SEL     <= instr[13:9];
    CARRYIN <= instr[8];
    alu_a   <= regs[instr[5:4]];
    alu_b   <= regs[instr[3:2]];
    state   <= LATCH;
end
```

- 명령어에 들어 있는 정보대로 **ALU의 입력 핀(SEL, CARRYIN, A, B)을 세팅**합니다.
- 아직 결과를 저장하지 않고 `LATCH`로 넘어갑니다. 이유는 아래에서 설명합니다.

**(4) 그 밖의 값**

```verilog
default: begin
    state <= NEXT;
end
```

- 정의되지 않은 명령(`2'b11`)은 그냥 건너뜁니다.

### 7-4. LATCH 상태 — ALU 결과 저장

```verilog
LATCH: begin
    $display("PC=%0d ALU SEL=%b Cin=%b A=%0d B=%0d -> Z=%0d",
             pc, SEL, CARRYIN, alu_a, alu_b, Z);
    regs[instr[7:6]] <= Z;
    state <= NEXT;
end
```

**왜 EXEC에서 바로 저장하지 않고 LATCH가 따로 있을까?**

1. `EXEC`에서 `SEL`, `alu_a`, `alu_b`를 `<=`로 넣었습니다. → 이 값들은 **EXEC 클럭이 끝난 뒤에야** 실제로 바뀝니다.
2. 그 값이 ALU에 들어가면 ALU(조합회로)가 `Z`를 계산합니다.
3. 따라서 **한 클럭을 더 기다린 `LATCH`** 에서야 `Z`가 올바른 결과가 되어 있습니다.

즉, "입력을 넣고 → 한 클럭 기다린 뒤 → 결과를 읽는다"는 순서를 지키기 위한 상태입니다. EXEC에서 곧바로 `Z`를 읽으면 **이전 입력에 대한 낡은 값**을 읽게 됩니다.

### 7-5. NEXT 상태 — 다음 명령어로

```verilog
NEXT: begin
    pc    <= pc + 1;
    state <= FETCH;
end
```

- pc를 1 올리고 다시 `FETCH`로 돌아갑니다.

### 7-6. default

```verilog
default: begin
    state <= FETCH;
end
```

- 있을 수 없는 상태 값에 빠졌을 때 안전하게 `FETCH`로 복귀시키는 안전장치입니다.

---

## 8. 한 명령어에 걸리는 클럭 수

| 명령어 | 거치는 상태 | 클럭 수 |
|---|---|:---:|
| LOADI | FETCH → EXEC → NEXT | 3 |
| ALU 연산 | FETCH → EXEC → LATCH → NEXT | 4 |
| HALT | FETCH → EXEC (→ `$finish`) | 2 |

예) LOADI 2개 + ALU 1개 + HALT = 3 + 3 + 4 + 2 = **12클럭 = 120ns**

---

## 9. 타임아웃 (안전장치)

```verilog
initial begin
    #200;
    $display("TIMEOUT");
    $finish;
end
```

- 200ns가 지나도 `HALT`에 도달하지 못하면 `TIMEOUT`을 출력하고 강제 종료합니다.
- 프로그램이 멈추거나 무한 루프에 빠져도 시뮬레이션이 영원히 돌지 않게 해 줍니다.
- 클럭 주기가 10ns이므로 **20클럭**까지만 허용됩니다. 명령어를 많이 늘리면 이 값도 늘려야 합니다. (예: ALU 연산이 많아지면 `#500` 등)

---

## 10. 시뮬레이션 시간 흐름 예시 (3 + 7 프로그램)

```
FETCH(pc=0) → EXEC: LOADI R0=3 → NEXT
FETCH(pc=1) → EXEC: LOADI R1=7 → NEXT
FETCH(pc=2) → EXEC: ALU 입력 세팅 → LATCH: R2 = Z → NEXT
FETCH(pc=3) → EXEC: HALT → R2 확인 → PASS/FAIL → $finish
```

콘솔에는 대략 이런 로그가 찍힙니다.

```
PC=0 LOADI R0 = 3
PC=1 LOADI R1 = 7
PC=2 ALU SEL=xxxxx Cin=0 A=3 B=7 -> Z=10
PC=3 HALT
FINAL a=3 b=7 result=10
PASS: result = 10
```

---

## 11. 자주 하는 실수 / 확인 포인트

1. **`alu_program.hex` 위치**: 시뮬레이터 실행 폴더에 없으면 명령어가 `x`가 됩니다.
2. **hex 명령어 개수**: `prog`는 5칸이라 5개를 넘기면 안 됩니다.
3. **SEL 값**: "덧셈"에 해당하는 SEL 코드는 `CH2_ALU` 설계에 따라 다릅니다.
4. **기대값 10 고정**: HALT에서 `R2 == 10`만 검사하므로, 프로그램을 바꾸면 이 기대값도 같이 바꿔야 합니다.
5. **타임아웃 시간**: 명령어가 늘면 `#200`을 늘려야 합니다.
6. **`<=`의 지연 효과**: 값이 한 클럭 늦게 반영된다는 점이 `LATCH` 상태가 필요한 이유입니다.

---

## 12. 한 문장 정리

> 이 테스트벤치는 **"FETCH → EXEC → (LATCH) → NEXT" 상태 머신으로 hex 프로그램을 한 줄씩 실행하며 ALU를 검사하고, 마지막 `HALT`에서 `R2 == 10` 여부로 PASS/FAIL을 판정**하는 미니 CPU 형태의 테스트벤치입니다.
