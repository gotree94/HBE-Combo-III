// ============================================================================
// DOOR_LOCK.V  -  도어락(비밀번호) 시스템
//
//  BUS_SW1~8 (딥스위치)  : 비밀번호
//  SW1~8     (택트)      : 키 입력 (누른 키의 비트를 1로 저장, 눌릴 때마다 입력 횟수 +1)
//  SW9       (OPEN)      : 누르면 입력값과 BUS_SW 비교
//  SW10      (CLEAR)     : 입력 초기화
//
//  일치   : 스텝모터 왼쪽 1바퀴 -> 오른쪽 1바퀴, 피에조 도-미-솔, VFD "DOOR OPEN!!!!"
//  불일치 : 피에조 비프 + LED 전체 점멸, VFD "PASSWORD WRONG!!"
//           (경고 중 재입력 후 SW9 일치 시 경고 해제, 모터 동작)
//
//  클럭 : 50MHz 하나만 사용하고, 느린 동작은 clock-enable(tick) 로 분배
//         (게이티드/분주 클럭을 만들지 않아 타이밍 문제가 없음)
// ============================================================================


// ----------------------------------------------------------------------------
// 1) 클럭 분배 : 50MHz -> 1ms tick
// ----------------------------------------------------------------------------
module CLK_TICK #(parameter CLK_HZ = 50_000_000)
(
    input      CLK,
    input      RESETN,
    output reg TICK_1MS
);
    localparam DIV = CLK_HZ / 1000;     // 50,000
    reg [15:0] CNT;

    always @(posedge CLK) begin
        if (~RESETN) begin
            CNT      <= 16'd0;
            TICK_1MS <= 1'b0;
        end
        else if (CNT >= DIV - 1) begin
            CNT      <= 16'd0;
            TICK_1MS <= 1'b1;
        end
        else begin
            CNT      <= CNT + 16'd1;
            TICK_1MS <= 1'b0;
        end
    end
endmodule


// ----------------------------------------------------------------------------
// 2) 택트 스위치 디바운스 + 눌림 펄스 (active-low 입력, 눌림 시 1클럭 펄스)
// ----------------------------------------------------------------------------
module BTN_DEBOUNCE #(parameter N = 10, parameter STABLE_MS = 10)
(
    input              CLK,
    input              RESETN,
    input              TICK_1MS,
    input  [N-1:0]     DIN_N,       // 평소 1, 누르면 0
    output reg [N-1:0] PRESS        // 눌린 순간 1클럭 펄스
);
    reg [N-1:0] S1, S2, STABLE;
    reg [7:0]   CNT [0:N-1];

    genvar i;
    generate
        for (i = 0; i < N; i = i + 1) begin : G_DB
            always @(posedge CLK) begin
                if (~RESETN) begin
                    S1[i]     <= 1'b1;
                    S2[i]     <= 1'b1;
                    STABLE[i] <= 1'b1;
                    CNT[i]    <= 8'd0;
                    PRESS[i]  <= 1'b0;
                end
                else begin
                    S1[i]    <= DIN_N[i];     // 2단 동기화
                    S2[i]    <= S1[i];
                    PRESS[i] <= 1'b0;

                    if (S2[i] == STABLE[i])
                        CNT[i] <= 8'd0;
                    else if (TICK_1MS) begin
                        if (CNT[i] >= STABLE_MS - 1) begin
                            STABLE[i] <= S2[i];
                            CNT[i]    <= 8'd0;
                            if (S2[i] == 1'b0)
                                PRESS[i] <= 1'b1;   // falling edge (눌림)
                        end
                        else
                            CNT[i] <= CNT[i] + 8'd1;
                    end
                end
            end
        end
    endgenerate
endmodule


// ----------------------------------------------------------------------------
// 3) 키 입력 저장 : 눌린 키(SW1~8)의 비트를 1로 저장, 입력 횟수 카운트(최대 8)
// ----------------------------------------------------------------------------
module KEY_ENTRY
(
    input            CLK,
    input            RESETN,
    input  [7:0]     KEY_PRESS,     // SW1~8 눌림 펄스
    input            CLR,           // 입력 초기화
    output reg [7:0] ENTERED,
    output reg [3:0] COUNT,
    output           FULL           // 8개 입력 완료
);
    assign FULL = (COUNT >= 4'd8);

    always @(posedge CLK) begin
        if (~RESETN | CLR) begin
            ENTERED <= 8'h00;
            COUNT   <= 4'd0;
        end
        else if (|KEY_PRESS) begin
            ENTERED <= ENTERED | KEY_PRESS;
            if (~FULL)
                COUNT <= COUNT + 4'd1;      // LED 막대 표시용, 8에서 포화
        end
    end
endmodule


// ----------------------------------------------------------------------------
// 4) 메인 제어 FSM
//      IDLE  : 입력 대기
//      ALARM : 오입력 경고 (비프 + LED 점멸), 재입력 허용
//      OPEN  : 문 열림 동작 (모터 + 도미솔)
// ----------------------------------------------------------------------------
module DOOR_FSM
(
    input      CLK,
    input      RESETN,
    input      OPEN_PRESS,      // SW9
    input      FULL,
    input      MATCH,
    input      MOTOR_DONE,
    input      MELODY_DONE,
    output reg ENTRY_CLR,
    output reg ALARM,
    output reg MOTOR_START,
    output reg MELODY_START,
    output [1:0] MSG            // VFD 메시지: 0=대기, 1=DOOR OPEN, 2=PASSWORD WRONG
);
    parameter S_IDLE  = 2'd0,
              S_ALARM = 2'd1,
              S_OPEN  = 2'd2;

    reg [1:0] STATE;
    reg       GOT_M, GOT_P;

    assign MSG = (STATE == S_OPEN)  ? 2'd1 :
                 (STATE == S_ALARM) ? 2'd2 : 2'd0;

    always @(posedge CLK) begin
        if (~RESETN) begin
            STATE        <= S_IDLE;
            ENTRY_CLR    <= 1'b0;
            ALARM        <= 1'b0;
            MOTOR_START  <= 1'b0;
            MELODY_START <= 1'b0;
            GOT_M        <= 1'b0;
            GOT_P        <= 1'b0;
        end
        else begin
            ENTRY_CLR    <= 1'b0;
            MOTOR_START  <= 1'b0;
            MELODY_START <= 1'b0;

            case (STATE)
                S_IDLE, S_ALARM : begin
                    if (OPEN_PRESS) begin
                        if (MATCH) begin                 // 일치 : 경고 해제 + 문 열기
                            STATE        <= S_OPEN;
                            ALARM        <= 1'b0;
                            MOTOR_START  <= 1'b1;
                            MELODY_START <= 1'b1;
                            GOT_M        <= 1'b0;
                            GOT_P        <= 1'b0;
                        end
                        else begin                       // 불일치 : 경고, 입력 초기화 후 재입력
                            STATE     <= S_ALARM;
                            ALARM     <= 1'b1;
                            ENTRY_CLR <= 1'b1;
                        end
                    end
                end

                S_OPEN : begin
                    if (MOTOR_DONE)  GOT_M <= 1'b1;
                    if (MELODY_DONE) GOT_P <= 1'b1;
                    if ((GOT_M | MOTOR_DONE) && (GOT_P | MELODY_DONE)) begin
                        STATE     <= S_IDLE;
                        ENTRY_CLR <= 1'b1;
                    end
                end

                default : STATE <= S_IDLE;
            endcase
        end
    end
endmodule


// ----------------------------------------------------------------------------
// 5) 스텝모터 : START 시 왼쪽 1바퀴 -> 오른쪽 1바퀴, 끝나면 DONE 펄스
//    (참고 코드 STEP 시퀀스: 1100 -> 0110 -> 0011 -> 1001)
// ----------------------------------------------------------------------------
module STEP_MOTOR #(parameter STEPS_PER_REV = 200,   // 1바퀴 스텝 수 (모터에 맞게 수정)
                    parameter STEP_MS       = 5)     // 스텝 간격(ms)
(
    input      CLK,
    input      RESETN,
    input      TICK_1MS,
    input      START,
    output     STEP_A,
    output     STEP_B,
    output     STEP_AN,
    output     STEP_BN,
    output reg DONE
);
    parameter M_IDLE = 2'd0, M_LEFT = 2'd1, M_RIGHT = 2'd2;

    reg [1:0]  ST;
    reg [1:0]  PHASE;
    reg [15:0] STEP_CNT;
    reg [7:0]  MS_CNT;
    reg [3:0]  COIL;

    always @(posedge CLK) begin
        if (~RESETN) begin
            ST       <= M_IDLE;
            PHASE    <= 2'd0;
            STEP_CNT <= 16'd0;
            MS_CNT   <= 8'd0;
            DONE     <= 1'b0;
        end
        else begin
            DONE <= 1'b0;

            case (ST)
                M_IDLE : begin
                    if (START) begin
                        ST       <= M_LEFT;
                        STEP_CNT <= 16'd0;
                        MS_CNT   <= 8'd0;
                    end
                end

                M_LEFT, M_RIGHT : begin
                    if (TICK_1MS) begin
                        if (MS_CNT >= STEP_MS - 1) begin
                            MS_CNT <= 8'd0;
                            // 왼쪽 = 위상 증가, 오른쪽 = 위상 감소 (반대로 돌면 둘을 맞바꿀 것)
                            if (ST == M_LEFT) PHASE <= PHASE + 2'd1;
                            else              PHASE <= PHASE - 2'd1;

                            if (STEP_CNT >= STEPS_PER_REV - 1) begin
                                STEP_CNT <= 16'd0;
                                if (ST == M_LEFT)
                                    ST <= M_RIGHT;
                                else begin
                                    ST   <= M_IDLE;
                                    DONE <= 1'b1;
                                end
                            end
                            else
                                STEP_CNT <= STEP_CNT + 16'd1;
                        end
                        else
                            MS_CNT <= MS_CNT + 8'd1;
                    end
                end

                default : ST <= M_IDLE;
            endcase
        end
    end

    always @(*) begin
        if (ST == M_IDLE)
            COIL = 4'b0000;                // 정지 시 코일 OFF
        else
            case (PHASE)
                2'd0 : COIL = 4'b1100;
                2'd1 : COIL = 4'b0110;
                2'd2 : COIL = 4'b0011;
                2'd3 : COIL = 4'b1001;
                default : COIL = 4'b0000;
            endcase
    end

    assign STEP_A  = COIL[3];
    assign STEP_B  = COIL[2];
    assign STEP_AN = COIL[1];
    assign STEP_BN = COIL[0];
endmodule


// ----------------------------------------------------------------------------
// 6) 톤 발생기 : 50MHz 기준 반주기 카운트(HALF)로 사각파 생성 (HALF=0 이면 무음)
// ----------------------------------------------------------------------------
module TONE_GEN
(
    input            CLK,
    input            RESETN,
    input  [15:0]    HALF,
    output reg       TONE
);
    reg [15:0] CNT;

    always @(posedge CLK) begin
        if (~RESETN || HALF == 16'd0) begin
            CNT  <= 16'd0;
            TONE <= 1'b0;
        end
        else if (CNT >= HALF - 1) begin
            CNT  <= 16'd0;
            TONE <= ~TONE;
        end
        else
            CNT <= CNT + 16'd1;
    end
endmodule


// ----------------------------------------------------------------------------
// 7) 피에조 제어 : 멜로디(도-미-솔) / 경고 비프
// ----------------------------------------------------------------------------
module PIEZO_CTRL #(parameter NOTE_MS = 300,     // 음 길이
                    parameter BEEP_MS = 150)     // 비프 ON/OFF 길이
(
    input      CLK,
    input      RESETN,
    input      TICK_1MS,
    input      MELODY_START,
    input      ALARM,
    output     PIEZO,
    output reg MELODY_DONE
);
    // 50MHz / (2 * 주파수)
    localparam HALF_DO   = 16'd47755;   // C5  523.25Hz
    localparam HALF_MI   = 16'd37921;   // E5  659.26Hz
    localparam HALF_SOL  = 16'd31888;   // G5  783.99Hz
    localparam HALF_BEEP = 16'd25000;   //     1kHz

    reg        PLAYING;
    reg [1:0]  NOTE_IDX;
    reg [8:0]  NOTE_CNT;
    reg [8:0]  BEEP_CNT;
    reg        BEEP_ON;
    reg [15:0] HALF;

    // 멜로디 시퀀서
    always @(posedge CLK) begin
        if (~RESETN) begin
            PLAYING     <= 1'b0;
            NOTE_IDX    <= 2'd0;
            NOTE_CNT    <= 9'd0;
            MELODY_DONE <= 1'b0;
        end
        else begin
            MELODY_DONE <= 1'b0;

            if (~PLAYING) begin
                if (MELODY_START) begin
                    PLAYING  <= 1'b1;
                    NOTE_IDX <= 2'd0;
                    NOTE_CNT <= 9'd0;
                end
            end
            else if (TICK_1MS) begin
                if (NOTE_CNT >= NOTE_MS - 1) begin
                    NOTE_CNT <= 9'd0;
                    if (NOTE_IDX == 2'd2) begin
                        PLAYING     <= 1'b0;
                        MELODY_DONE <= 1'b1;
                    end
                    else
                        NOTE_IDX <= NOTE_IDX + 2'd1;
                end
                else
                    NOTE_CNT <= NOTE_CNT + 9'd1;
            end
        end
    end

    // 경고 비프 ON/OFF 타이밍
    always @(posedge CLK) begin
        if (~RESETN | ~ALARM) begin
            BEEP_CNT <= 9'd0;
            BEEP_ON  <= 1'b1;
        end
        else if (TICK_1MS) begin
            if (BEEP_CNT >= BEEP_MS - 1) begin
                BEEP_CNT <= 9'd0;
                BEEP_ON  <= ~BEEP_ON;
            end
            else
                BEEP_CNT <= BEEP_CNT + 9'd1;
        end
    end

    // 출력할 음 선택
    always @(*) begin
        if (PLAYING) begin
            case (NOTE_IDX)
                2'd0    : HALF = HALF_DO;
                2'd1    : HALF = HALF_MI;
                2'd2    : HALF = HALF_SOL;
                default : HALF = 16'd0;
            endcase
        end
        else if (ALARM && BEEP_ON)
            HALF = HALF_BEEP;
        else
            HALF = 16'd0;
    end

    TONE_GEN U_TONE (.CLK(CLK), .RESETN(RESETN), .HALF(HALF), .TONE(PIEZO));
endmodule


// ----------------------------------------------------------------------------
// 8) LED 제어
//      평소 : LED1~8 = 입력된 키, LED9~16 = 입력 횟수(막대 표시)
//      경고 : 16개 전체 점멸
// ----------------------------------------------------------------------------
module LED_CTRL #(parameter BLINK_MS = 250)
(
    input             CLK,
    input             RESETN,
    input             TICK_1MS,
    input             ALARM,
    input  [7:0]      ENTERED,
    input  [3:0]      COUNT,
    output [15:0]     LED_O          // bit0 = LED1 ... bit15 = LED16 (active high)
);
    reg [8:0] CNT;
    reg       BLINK;

    always @(posedge CLK) begin
        if (~RESETN | ~ALARM) begin
            CNT   <= 9'd0;
            BLINK <= 1'b1;
        end
        else if (TICK_1MS) begin
            if (CNT >= BLINK_MS - 1) begin
                CNT   <= 9'd0;
                BLINK <= ~BLINK;
            end
            else
                CNT <= CNT + 9'd1;
        end
    end

    wire [7:0] BAR = (8'hFF >> (4'd8 - COUNT));   // COUNT 0~8

    assign LED_O = ALARM ? (BLINK ? 16'hFFFF : 16'h0000)
                         : {BAR, ENTERED};
endmodule


// ----------------------------------------------------------------------------
// 9) VFD 제어 : 메시지(MSG_SEL)가 바뀔 때마다 화면을 지우고 1번째 줄에 문자열 출력
//    - 1ms tick 기준으로 한 바이트를 4단계(데이터 세팅 -> E=1 -> E=0(래치) -> 대기)로 기록
//    - 초기화 순서는 참고 코드(VFD)와 동일: FUNCTION SET(3C) -> DISP ON(0C) -> ENTRY MODE(06)
// ----------------------------------------------------------------------------
module VFD_CTRL
(
    input            CLK,
    input            RESETN,
    input            TICK_1MS,
    input  [1:0]     MSG_SEL,       // 0=ENTER PASSWORD, 1=DOOR OPEN, 2=PASSWORD WRONG
    output reg       LCD_RS,
    output reg       LCD_RW,
    output reg       LCD_E,
    output reg [7:0] LCD_DATA
);
    // 16글자(128bit) 고정 길이 문자열
    localparam [127:0] MSG_IDLE  = "ENTER PASSWORD  ";
    localparam [127:0] MSG_OPEN  = "DOOR OPEN!!!!   ";
    localparam [127:0] MSG_WRONG = "PASSWORD WRONG!!";

    parameter S_PWR = 2'd0, S_WRITE = 2'd1, S_IDLE = 2'd2;

    // STEP 0:FUNCTION SET  1:DISP ON  2:ENTRY MODE  3:CLEAR  4:LINE1 주소  5~20:문자 16개
    localparam [5:0] STEP_CLEAR = 6'd3,
                     STEP_LAST  = 6'd20;

    reg [1:0] ST, PH, SHOWN;
    reg [5:0] STEP;
    reg [6:0] PWR_CNT;
    reg       XW;                   // CLEAR 명령 추가 대기

    // 현재 표시 중인 메시지
    reg [127:0] MSG_STR;
    always @(*) begin
        case (SHOWN)
            2'd1    : MSG_STR = MSG_OPEN;
            2'd2    : MSG_STR = MSG_WRONG;
            default : MSG_STR = MSG_IDLE;
        endcase
    end

    wire [3:0] IDX  = STEP - 6'd5;
    wire [7:0] CHAR = MSG_STR[127 - 8*IDX -: 8];

    // STEP 별 {RS, RW, DATA}
    reg [9:0] STEP_DATA;
    always @(*) begin
        case (STEP)
            6'd0    : STEP_DATA = {1'b0, 1'b0, 8'h3C};
            6'd1    : STEP_DATA = {1'b0, 1'b0, 8'h0C};
            6'd2    : STEP_DATA = {1'b0, 1'b0, 8'h06};
            6'd3    : STEP_DATA = {1'b0, 1'b0, 8'h01};
            6'd4    : STEP_DATA = {1'b0, 1'b0, 8'h80};
            default : STEP_DATA = {1'b1, 1'b0, CHAR};
        endcase
    end

    always @(posedge CLK) begin
        if (~RESETN) begin
            ST       <= S_PWR;
            PH       <= 2'd0;
            STEP     <= 6'd0;
            PWR_CNT  <= 7'd0;
            XW       <= 1'b0;
            SHOWN    <= 2'd0;
            LCD_E    <= 1'b0;
            LCD_RS   <= 1'b0;
            LCD_RW   <= 1'b0;
            LCD_DATA <= 8'h00;
        end
        else begin
            case (ST)
                // 전원 투입 후 100ms 대기
                S_PWR : begin
                    if (TICK_1MS) begin
                        if (PWR_CNT >= 7'd99) begin
                            ST   <= S_WRITE;
                            STEP <= 6'd0;
                            PH   <= 2'd0;
                        end
                        else
                            PWR_CNT <= PWR_CNT + 7'd1;
                    end
                end

                S_WRITE : begin
                    if (TICK_1MS) begin
                        case (PH)
                            2'd0 : begin
                                LCD_RS   <= STEP_DATA[9];
                                LCD_RW   <= STEP_DATA[8];
                                LCD_DATA <= STEP_DATA[7:0];
                                LCD_E    <= 1'b0;
                                PH       <= 2'd1;
                            end
                            2'd1 : begin
                                LCD_E <= 1'b1;
                                PH    <= 2'd2;
                            end
                            2'd2 : begin
                                LCD_E <= 1'b0;          // 하강 엣지에서 래치
                                PH    <= 2'd3;
                            end
                            2'd3 : begin
                                if (STEP == STEP_CLEAR && ~XW)
                                    XW <= 1'b1;         // CLEAR 는 1ms 더 대기 (>1.64ms)
                                else begin
                                    XW <= 1'b0;
                                    PH <= 2'd0;
                                    if (STEP >= STEP_LAST)
                                        ST <= S_IDLE;
                                    else
                                        STEP <= STEP + 6'd1;
                                end
                            end
                        endcase
                    end
                end

                // 메시지가 바뀌면 화면을 지우고 다시 출력
                S_IDLE : begin
                    if (MSG_SEL != SHOWN) begin
                        SHOWN <= MSG_SEL;
                        STEP  <= STEP_CLEAR;
                        PH    <= 2'd0;
                        ST    <= S_WRITE;
                    end
                end

                default : ST <= S_PWR;
            endcase
        end
    end
endmodule


// ----------------------------------------------------------------------------
// 10) TOP
// ----------------------------------------------------------------------------
module DOOR_LOCK #(parameter LED_ACTIVE_LOW = 0)
(
    input         CLK2,             // 50MHz
    input         RESETN,
    input  [10:1] SW,               // 택트 스위치 (평소 1, 누르면 0)
    input  [8:1]  BUS_SW,           // 딥스위치 (비밀번호)
    output [16:1] LED,
    output        PIEZO,
    output        STEP_A, STEP_B, STEP_AN, STEP_BN,
    output        VFD_RS, VFD_RW, VFD_E,
    output [7:0]  VFD_D
);
    wire        TICK_1MS;
    wire [9:0]  PRESS;
    wire [7:0]  ENTERED;
    wire [3:0]  COUNT;
    wire        FULL, MATCH, ALARM;
    wire        ENTRY_CLR_FSM, MOTOR_START, MELODY_START, MOTOR_DONE, MELODY_DONE;
    wire [15:0] LED_O;
    wire [1:0]  MSG;

    // 딥스위치 동기화
    reg [7:0] BS1, BS2;
    always @(posedge CLK2) begin
        BS1 <= BUS_SW;
        BS2 <= BS1;
    end

    assign MATCH = (ENTERED == BS2);

    CLK_TICK U_TICK (.CLK(CLK2), .RESETN(RESETN), .TICK_1MS(TICK_1MS));

    BTN_DEBOUNCE #(.N(10), .STABLE_MS(10)) U_DB
        (.CLK(CLK2), .RESETN(RESETN), .TICK_1MS(TICK_1MS), .DIN_N(SW), .PRESS(PRESS));

    // PRESS[7:0]=SW1~8, PRESS[8]=SW9(OPEN), PRESS[9]=SW10(CLEAR)
    KEY_ENTRY U_ENTRY
        (.CLK(CLK2), .RESETN(RESETN), .KEY_PRESS(PRESS[7:0]),
         .CLR(PRESS[9] | ENTRY_CLR_FSM),
         .ENTERED(ENTERED), .COUNT(COUNT), .FULL(FULL));

    DOOR_FSM U_FSM
        (.CLK(CLK2), .RESETN(RESETN), .OPEN_PRESS(PRESS[8]), .FULL(FULL), .MATCH(MATCH),
         .MOTOR_DONE(MOTOR_DONE), .MELODY_DONE(MELODY_DONE),
         .ENTRY_CLR(ENTRY_CLR_FSM), .ALARM(ALARM),
         .MOTOR_START(MOTOR_START), .MELODY_START(MELODY_START), .MSG(MSG));

    STEP_MOTOR #(.STEPS_PER_REV(200), .STEP_MS(5)) U_MOTOR
        (.CLK(CLK2), .RESETN(RESETN), .TICK_1MS(TICK_1MS), .START(MOTOR_START),
         .STEP_A(STEP_A), .STEP_B(STEP_B), .STEP_AN(STEP_AN), .STEP_BN(STEP_BN),
         .DONE(MOTOR_DONE));

    PIEZO_CTRL U_PIEZO
        (.CLK(CLK2), .RESETN(RESETN), .TICK_1MS(TICK_1MS),
         .MELODY_START(MELODY_START), .ALARM(ALARM),
         .PIEZO(PIEZO), .MELODY_DONE(MELODY_DONE));

    LED_CTRL U_LED
        (.CLK(CLK2), .RESETN(RESETN), .TICK_1MS(TICK_1MS), .ALARM(ALARM),
         .ENTERED(ENTERED), .COUNT(COUNT), .LED_O(LED_O));

    VFD_CTRL U_VFD
        (.CLK(CLK2), .RESETN(RESETN), .TICK_1MS(TICK_1MS), .MSG_SEL(MSG),
         .LCD_RS(VFD_RS), .LCD_RW(VFD_RW), .LCD_E(VFD_E), .LCD_DATA(VFD_D));

    assign LED = LED_ACTIVE_LOW ? ~LED_O : LED_O;
endmodule
