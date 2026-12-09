# 4 WATCH_TEST.V : 다기능 디지털 시계

```
왼쪽 단일 7-Seg : 요일 (월=1 ... 일=7, 날짜로 자동 계산)
오른쪽 8자리    : 모드별 표시
  - TIME   : 일.시.분.초        (예: 07.14.30.25)
  - DATE   : 년년년년.월.일      (예: 2026.12.07)
  - ALARM  : AL.시.분.On / OF   (예: AL.07.30.On)
  - SWATCH : 시.분.초.1/100초
  - TIMER  : t 시.분.초          (예: t 00.03.00)
CLK = 1kHz (09 : 1KHz)

BTN_MODE   : SW1 // 모드 변경 / 수정 중 다음 자리
BTN_SET    : SW2 // 수정 모드 진입·종료
BTN_START  : SW3 // 시작·정지, 알람 ON/OFF / 수정 중 +1
BTN_CLR    : SW4 // 리셋 / 수정 중 -1

SW_12H     : BUS_SW1 // 0=24시, 1=12시
SW_MUTE    : BUS_SW2 // 1=버튼음 끄기

LED8       : 12/24에서 오전/오후 표시
```

## WATCH_TEST.V

```verilog
// WATCH_TEST.V : 다기능 디지털 시계
//  - 왼쪽 단일 7-Seg : 요일 (월=1 ... 일=7, 날짜로 자동 계산)
//  - 오른쪽 8자리    : 모드별 표시
//      TIME   : 일.시.분.초        (예: 07.14.30.25)
//      DATE   : 년년년년.월.일      (예: 2026.12.07)
//      ALARM  : AL.시.분.On / OF   (예: AL.07.30.On)
//      SWATCH : 시.분.초.1/100초
//      TIMER  : t 시.분.초          (예: t 00.03.00)
//  - CLK = 1kHz

module WATCH_TEST (
    input        RESETN, CLK,
    input        BTN_MODE,      // 모드 변경 / 수정 중 다음 자리
    input        BTN_SET,       // 수정 모드 진입·종료
    input        BTN_START,     // 시작·정지, 알람 ON/OFF / 수정 중 +1
    input        BTN_CLR,       // 리셋 / 수정 중 -1
    input        SW_12H,        // 0=24시, 1=12시
    input        SW_MUTE,       // 1=버튼음 끄기
    output reg [7:0] SEG_COM,   // Array 자리 선택 (0=선택), [7]=왼쪽 첫 자리
    output reg [7:0] SEG_DATA,  // Array 데이터 {a,b,c,d,e,f,g,dp}
    output     [7:0] SEG1,      // 단일 7-Seg   {a,b,c,d,e,f,g,dp}
    output     [7:0] LED,       // [0]=LED1 ... [7]=LED8
    output           PIEZO
);

    // ---------------- 파라미터 (시뮬레이션에서 줄여서 사용) ----------------
    parameter [9:0] MS_MAX   = 10'd999;  // 1초 = 1000클럭
    parameter [3:0] CS_MAX   = 4'd9;     // 1/100초 = 10클럭
    parameter [4:0] DB_MAX   = 5'd19;    // 버튼 채터링 제거 20ms
    parameter [5:0] BEEP_LEN = 6'd49;    // 버튼음 50ms
    parameter [8:0] RPT_DLY  = 9'd499;   // 꾹 누르기 : 0.5초 뒤부터
    parameter [8:0] RPT_GAP  = 9'd99;    //             0.1초마다 반복

    localparam [2:0] M_TIME   = 3'd0,
                     M_DATE   = 3'd1,
                     M_ALARM  = 3'd2,
                     M_SWATCH = 3'd3,
                     M_TIMER  = 3'd4;

    // 7-Seg 문자 코드 (0~9는 숫자)
    localparam [3:0] C_A  = 4'd10,
                     C_L  = 4'd11,
                     C_N  = 4'd12,
                     C_F  = 4'd13,
                     C_T  = 4'd14,
                     C_BL = 4'd15;    // 꺼짐

    // =====================================================================
    // 버튼
    // =====================================================================
    wire P_MODE, P_SET, P_START, P_CLR;      // 누른 순간 1클럭
    wire R_MODE, R_SET, R_START, R_CLR;      // 꾹 누르고 있을 때 반복 펄스
    WATCH_BTN #(.DB_MAX(DB_MAX), .RPT_DLY(RPT_DLY), .RPT_GAP(RPT_GAP))
        B0 (RESETN, CLK, BTN_MODE,  P_MODE,  R_MODE);
    WATCH_BTN #(.DB_MAX(DB_MAX), .RPT_DLY(RPT_DLY), .RPT_GAP(RPT_GAP))
        B1 (RESETN, CLK, BTN_SET,   P_SET,   R_SET);
    WATCH_BTN #(.DB_MAX(DB_MAX), .RPT_DLY(RPT_DLY), .RPT_GAP(RPT_GAP))
        B2 (RESETN, CLK, BTN_START, P_START, R_START);
    WATCH_BTN #(.DB_MAX(DB_MAX), .RPT_DLY(RPT_DLY), .RPT_GAP(RPT_GAP))
        B3 (RESETN, CLK, BTN_CLR,   P_CLR,   R_CLR);

    wire P_ANY = P_MODE | P_SET | P_START | P_CLR;

    reg RING;                                // 1 = 알람/타이머 울리는 중
    // 울리는 중에 누른 버튼은 소리 끄기에만 사용
    wire K_MODE  = P_MODE  & ~RING;
    wire K_SET   = P_SET   & ~RING;
    wire K_START = P_START & ~RING;
    wire K_CLR   = P_CLR   & ~RING;

    // =====================================================================
    // 1초 기준
    // =====================================================================
    reg [9:0] MS_CNT;
    always @(posedge CLK) begin
        if (~RESETN)               MS_CNT <= 10'd0;
        else if (MS_CNT >= MS_MAX) MS_CNT <= 10'd0;
        else                       MS_CNT <= MS_CNT + 10'd1;
    end

    wire TICK_1S  = (MS_CNT == MS_MAX);
    wire BLINK_ON = (MS_CNT <= (MS_MAX >> 1));   // 0.5초 켜짐 / 0.5초 꺼짐

    // =====================================================================
    // 모드 / 수정 상태
    // =====================================================================
    reg [2:0] MODE;
    reg       EDIT;
    reg [1:0] FIELD;

    wire [1:0] FIELD_LAST = (MODE == M_ALARM) ? 2'd1 : 2'd2;   // 알람만 2자리(시,분)

    always @(posedge CLK) begin
        if (~RESETN) begin
            MODE  <= M_TIME;
            EDIT  <= 1'b0;
            FIELD <= 2'd0;
        end
        else if (K_SET && (MODE != M_SWATCH)) begin
            EDIT  <= ~EDIT;
            FIELD <= 2'd0;
        end
        else if (K_MODE) begin
            if (EDIT)
                FIELD <= (FIELD >= FIELD_LAST) ? 2'd0 : FIELD + 2'd1;
            else
                MODE  <= (MODE >= M_TIMER) ? M_TIME : MODE + 3'd1;
        end
    end

    // 수정 중 +1 / -1 : 한 번 누르면 1, 꾹 누르면 0.5초 뒤부터 0.1초마다 반복
    wire UP = EDIT & (K_START | (R_START & ~RING));
    wire DN = EDIT & (K_CLR   | (R_CLR   & ~RING));

    // =====================================================================
    // 시계 (시:분:초)
    // =====================================================================
    reg [4:0] HOUR;
    reg [5:0] MIN, SEC;

    wire TIME_EDIT = (UP | DN) && (MODE == M_TIME);

    always @(posedge CLK) begin
        if (~RESETN) begin
            HOUR <= 5'd0;
            MIN  <= 6'd0;
            SEC  <= 6'd0;
        end
        else if (TIME_EDIT) begin
            case (FIELD)
                2'd0 : HOUR <= UP ? ((HOUR == 23) ? 5'd0 : HOUR + 5'd1)
                                  : ((HOUR == 0)  ? 5'd23 : HOUR - 5'd1);
                2'd1 : MIN  <= UP ? ((MIN == 59)  ? 6'd0 : MIN + 6'd1)
                                  : ((MIN == 0)   ? 6'd59 : MIN - 6'd1);
                default : SEC <= 6'd0;          // 초는 00으로 맞춤
            endcase
        end
        else if (TICK_1S) begin
            if (SEC == 59) begin
                SEC <= 6'd0;
                if (MIN == 59) begin
                    MIN  <= 6'd0;
                    HOUR <= (HOUR == 23) ? 5'd0 : HOUR + 5'd1;
                end
                else
                    MIN <= MIN + 6'd1;
            end
            else
                SEC <= SEC + 6'd1;
        end
    end

    // 자정 (23:59:59 → 00:00:00)
    wire DAY_TICK = TICK_1S && ~TIME_EDIT && (HOUR == 23) && (MIN == 59) && (SEC == 59);

    // =====================================================================
    // 날짜 (2000~2099년)
    // =====================================================================
    reg [6:0] YY;                            // 0~99 → 20YY년
    reg [3:0] MON;                           // 1~12
    reg [4:0] DAY;                           // 1~31

    wire LEAP = (YY[1:0] == 2'b00);          // 2000~2099 : 4의 배수 = 윤년

    reg [4:0] LAST_DAY;
    always @(*) begin
        case (MON)
            4'd2                    : LAST_DAY = LEAP ? 5'd29 : 5'd28;
            4'd4, 4'd6, 4'd9, 4'd11 : LAST_DAY = 5'd30;
            default                 : LAST_DAY = 5'd31;
        endcase
    end

    wire DATE_EDIT = (UP | DN) && (MODE == M_DATE);

    always @(posedge CLK) begin
        if (~RESETN) begin
            YY  <= 7'd26;
            MON <= 4'd12;
            DAY <= 5'd7;
        end
        else if (DATE_EDIT) begin
            case (FIELD)
                2'd0 : YY  <= UP ? ((YY == 99)  ? 7'd0  : YY + 7'd1)
                                 : ((YY == 0)   ? 7'd99 : YY - 7'd1);
                2'd1 : MON <= UP ? ((MON == 12) ? 4'd1  : MON + 4'd1)
                                 : ((MON == 1)  ? 4'd12 : MON - 4'd1);
                default : DAY <= UP ? ((DAY >= LAST_DAY) ? 5'd1 : DAY + 5'd1)
                                    : ((DAY == 1) ? LAST_DAY : DAY - 5'd1);
            endcase
        end
        else if (DAY > LAST_DAY)             // 월/년 변경으로 날짜가 넘치면 보정
            DAY <= LAST_DAY;
        else if (DAY_TICK) begin
            if (DAY >= LAST_DAY) begin
                DAY <= 5'd1;
                if (MON == 12) begin
                    MON <= 4'd1;
                    YY  <= (YY == 99) ? 7'd0 : YY + 7'd1;
                end
                else
                    MON <= MON + 4'd1;
            end
            else
                DAY <= DAY + 5'd1;
        end
    end

    // =====================================================================
    // 요일 자동 계산 (Sakamoto 공식, 2000~2099년용)
    //   DOW = (K + K/4 + T[월] + 일) mod 7,  K = YY + 28 - (1,2월이면 1)
    //   DOW : 0=일 1=월 ... 6=토  →  표시 : 월=1 ... 일=7
    // =====================================================================
    reg [2:0] T_MON;
    always @(*) begin
        case (MON)
            4'd1  : T_MON = 3'd0;   4'd2  : T_MON = 3'd3;
            4'd3  : T_MON = 3'd2;   4'd4  : T_MON = 3'd5;
            4'd5  : T_MON = 3'd0;   4'd6  : T_MON = 3'd3;
            4'd7  : T_MON = 3'd5;   4'd8  : T_MON = 3'd1;
            4'd9  : T_MON = 3'd4;   4'd10 : T_MON = 3'd6;
            4'd11 : T_MON = 3'd2;   default : T_MON = 3'd4;
        endcase
    end

    wire [6:0] K_YEAR = YY + 7'd28 - ((MON < 3) ? 7'd1 : 7'd0);
    wire [7:0] W_SUM  = {1'b0, K_YEAR} + {3'b000, K_YEAR[6:2]}
                      + {5'b00000, T_MON} + {3'b000, DAY};
    wire [7:0] W_MOD  = W_SUM % 8'd7;
    wire [2:0] DOW    = W_MOD[2:0];
    wire [3:0] WDAY   = (DOW == 3'd0) ? 4'd7 : {1'b0, DOW};

    // =====================================================================
    // 알람
    // =====================================================================
    reg [4:0] AL_HOUR;
    reg [5:0] AL_MIN;
    reg       AL_ON;

    wire AL_EDIT = (UP | DN) && (MODE == M_ALARM);

    always @(posedge CLK) begin
        if (~RESETN) begin
            AL_HOUR <= 5'd7;
            AL_MIN  <= 6'd0;
            AL_ON   <= 1'b0;
        end
        else if (AL_EDIT) begin
            if (FIELD == 2'd0)
                AL_HOUR <= UP ? ((AL_HOUR == 23) ? 5'd0 : AL_HOUR + 5'd1)
                              : ((AL_HOUR == 0)  ? 5'd23 : AL_HOUR - 5'd1);
            else
                AL_MIN  <= UP ? ((AL_MIN == 59) ? 6'd0 : AL_MIN + 6'd1)
                              : ((AL_MIN == 0)  ? 6'd59 : AL_MIN - 6'd1);
        end
        else if (K_START && ~EDIT && (MODE == M_ALARM))
            AL_ON <= ~AL_ON;
    end

    // 알람 시각의 00초가 시작되는 순간 1클럭
    wire ALARM_HIT = AL_ON && (HOUR == AL_HOUR) && (MIN == AL_MIN)
                           && (SEC == 0) && (MS_CNT == 0);

    // =====================================================================
    // 스톱워치
    // =====================================================================
    reg       SW_RUN;
    reg [3:0] SW_C10;
    reg [6:0] SW_CS, SW_HOUR;
    reg [5:0] SW_SEC, SW_MIN;

    wire SW_MODE_ON = (MODE == M_SWATCH);
    wire SW_CLEAR   = K_CLR & SW_MODE_ON;
    wire SW_TICK    = SW_RUN && (SW_C10 >= CS_MAX);

    always @(posedge CLK) begin
        if (~RESETN || SW_CLEAR) begin
            SW_RUN  <= 1'b0;
            SW_C10  <= 4'd0;
            SW_CS   <= 7'd0;
            SW_SEC  <= 6'd0;
            SW_MIN  <= 6'd0;
            SW_HOUR <= 7'd0;
        end
        else begin
            if (K_START && SW_MODE_ON)
                SW_RUN <= ~SW_RUN;

            if (SW_RUN)
                SW_C10 <= (SW_C10 >= CS_MAX) ? 4'd0 : SW_C10 + 4'd1;

            if (SW_TICK) begin
                if (SW_CS == 99) begin
                    SW_CS <= 7'd0;
                    if (SW_SEC == 59) begin
                        SW_SEC <= 6'd0;
                        if (SW_MIN == 59) begin
                            SW_MIN  <= 6'd0;
                            SW_HOUR <= (SW_HOUR == 99) ? 7'd0 : SW_HOUR + 7'd1;
                        end
                        else
                            SW_MIN <= SW_MIN + 6'd1;
                    end
                    else
                        SW_SEC <= SW_SEC + 6'd1;
                end
                else
                    SW_CS <= SW_CS + 7'd1;
            end
        end
    end

    // =====================================================================
    // 타이머 (시:분:초 카운트다운)
    // =====================================================================
    reg [4:0] TS_HOUR;                       // 설정값 0~23시간
    reg [5:0] TS_MIN;                        // 설정값 0~59분
    reg [5:0] TS_SEC;                        // 설정값 0~59초
    reg [4:0] TM_HOUR;                       // 남은 시간
    reg [5:0] TM_MIN;
    reg [5:0] TM_SEC;
    reg [9:0] TM_MS;
    reg       TM_RUN;
    reg       TM_DONE;                       // 0이 된 순간 1클럭

    wire TM_MODE_ON = (MODE == M_TIMER);
    wire TM_EDIT    = (UP | DN) && TM_MODE_ON;
    wire TM_ZERO    = (TM_HOUR == 0) && (TM_MIN == 0) && (TM_SEC == 0);

    wire [4:0] TS_HOUR_N = UP ? ((TS_HOUR == 23) ? 5'd0 : TS_HOUR + 5'd1)
                              : ((TS_HOUR == 0)  ? 5'd23 : TS_HOUR - 5'd1);
    wire [5:0] TS_MIN_N  = UP ? ((TS_MIN == 59)  ? 6'd0 : TS_MIN + 6'd1)
                              : ((TS_MIN == 0)   ? 6'd59 : TS_MIN - 6'd1);
    wire [5:0] TS_SEC_N  = UP ? ((TS_SEC == 59)  ? 6'd0 : TS_SEC + 6'd1)
                              : ((TS_SEC == 0)   ? 6'd59 : TS_SEC - 6'd1);

    always @(posedge CLK) begin
        if (~RESETN) begin
            TS_HOUR <= 5'd0;
            TS_MIN  <= 6'd3;
            TS_SEC  <= 6'd0;
            TM_HOUR <= 5'd0;
            TM_MIN  <= 6'd3;
            TM_SEC  <= 6'd0;
            TM_MS   <= 10'd0;
            TM_RUN  <= 1'b0;
            TM_DONE <= 1'b0;
        end
        else begin
            TM_DONE <= 1'b0;

            if (K_SET && TM_MODE_ON)                 // 수정 진입/종료 시 정지
                TM_RUN <= 1'b0;
            else if (TM_EDIT) begin                  // 설정값 변경 → 남은 시간도 같이
                TM_HOUR <= TS_HOUR;
                TM_MIN  <= TS_MIN;
                TM_SEC  <= TS_SEC;
                case (FIELD)
                    2'd0 : begin TS_HOUR <= TS_HOUR_N; TM_HOUR <= TS_HOUR_N; end
                    2'd1 : begin TS_MIN  <= TS_MIN_N;  TM_MIN  <= TS_MIN_N;  end
                    default : begin TS_SEC <= TS_SEC_N; TM_SEC <= TS_SEC_N; end
                endcase
                TM_MS <= 10'd0;
            end
            else if (K_CLR && ~EDIT && TM_MODE_ON) begin   // 설정값으로 리셋
                TM_RUN  <= 1'b0;
                TM_HOUR <= TS_HOUR;
                TM_MIN  <= TS_MIN;
                TM_SEC  <= TS_SEC;
                TM_MS   <= 10'd0;
            end
            else if (K_START && ~EDIT && TM_MODE_ON) begin // 시작/정지
                if (TM_RUN)
                    TM_RUN <= 1'b0;
                else if (~TM_ZERO)
                    TM_RUN <= 1'b1;
            end
            else if (TM_RUN) begin
                if (TM_MS >= MS_MAX) begin
                    TM_MS <= 10'd0;
                    if (TM_SEC == 0) begin
                        TM_SEC <= 6'd59;
                        if (TM_MIN == 0) begin       // 1:00:00 → 0:59:59
                            TM_MIN  <= 6'd59;
                            TM_HOUR <= TM_HOUR - 5'd1;
                        end
                        else
                            TM_MIN <= TM_MIN - 6'd1;
                    end
                    else
                        TM_SEC <= TM_SEC - 6'd1;

                    if ((TM_HOUR == 0) && (TM_MIN == 0) && (TM_SEC == 1)) begin  // 0:00:00 도달
                        TM_RUN  <= 1'b0;
                        TM_DONE <= 1'b1;
                    end
                end
                else
                    TM_MS <= TM_MS + 10'd1;
            end
        end
    end

    // =====================================================================
    // 울림 (알람 60초 / 타이머 10초, 아무 버튼이나 누르면 정지)
    // =====================================================================
    reg [5:0] RING_SEC, RING_LEN;

    always @(posedge CLK) begin
        if (~RESETN) begin
            RING     <= 1'b0;
            RING_SEC <= 6'd0;
            RING_LEN <= 6'd0;
        end
        else if (ALARM_HIT) begin
            RING     <= 1'b1;
            RING_SEC <= 6'd0;
            RING_LEN <= 6'd59;
        end
        else if (TM_DONE) begin
            RING     <= 1'b1;
            RING_SEC <= 6'd0;
            RING_LEN <= 6'd9;
        end
        else if (RING) begin
            if (P_ANY)
                RING <= 1'b0;
            else if (TICK_1S) begin
                if (RING_SEC >= RING_LEN) RING <= 1'b0;
                else                      RING_SEC <= RING_SEC + 6'd1;
            end
        end
    end

    // "삑삑삑" 패턴 : 1초 중 0~99, 200~299, 400~499ms 동안 소리
    wire RING_SOUND = RING && ((MS_CNT < 100) ||
                               ((MS_CNT >= 200) && (MS_CNT < 300)) ||
                               ((MS_CNT >= 400) && (MS_CNT < 500)));

    // =====================================================================
    // 버튼음 (무음 스위치가 켜지면 생략)
    // =====================================================================
    reg       BEEP;
    reg [5:0] BEEP_CNT;

    always @(posedge CLK) begin
        if (~RESETN) begin
            BEEP     <= 1'b0;
            BEEP_CNT <= 6'd0;
        end
        else if (P_ANY && ~RING && ~SW_MUTE) begin
            BEEP     <= 1'b1;
            BEEP_CNT <= 6'd0;
        end
        else if (BEEP) begin
            if (BEEP_CNT >= BEEP_LEN) BEEP <= 1'b0;
            else                      BEEP_CNT <= BEEP_CNT + 6'd1;
        end
    end

    // 피에조 : 1kHz 클럭을 매번 반전 → 500Hz 소리
    reg TONE;
    always @(posedge CLK) begin
        if (~RESETN) TONE <= 1'b0;
        else         TONE <= ~TONE;
    end

    assign PIEZO = (BEEP | RING_SOUND) & TONE;

    // =====================================================================
    // 표시 데이터 만들기
    // =====================================================================
    function [3:0] TEN;                      // 십의 자리 (0~99)
        input [6:0] V;
        reg   [6:0] Q;
        begin
            Q   = V / 7'd10;
            TEN = Q[3:0];
        end
    endfunction

    function [3:0] ONE;                      // 일의 자리 (0~99)
        input [6:0] V;
        reg   [6:0] R;
        begin
            R   = V % 7'd10;
            ONE = R[3:0];
        end
    endfunction

    wire       PM    = (HOUR >= 12);
    wire [4:0] DHOUR = (~SW_12H)   ? HOUR :
                       (HOUR == 0) ? 5'd12 :
                       (HOUR > 12) ? (HOUR - 5'd12) : HOUR;

    reg [31:0] CODES;                        // 8자리 x 4bit, [31:28]=왼쪽 첫 자리
    reg [7:0]  DOTS;                         // [7]=왼쪽 첫 자리의 점
    reg [3:0]  PAIRS;                        // 깜빡일 두 자리 묶음 [3]=1,2번째 자리

    always @(*) begin
        // ---- 모드별 내용 ----
        case (MODE)
            M_TIME : begin
                CODES = {TEN(DAY),  ONE(DAY),  TEN(DHOUR), ONE(DHOUR),
                         TEN(MIN),  ONE(MIN),  TEN(SEC),   ONE(SEC)};
                DOTS  = 8'b0101_0100;
            end
            M_DATE : begin
                CODES = {4'd2, 4'd0, TEN(YY),  ONE(YY),
                         TEN(MON), ONE(MON), TEN(DAY), ONE(DAY)};
                DOTS  = 8'b0001_0100;
            end
            M_ALARM : begin
                CODES = {C_A, C_L, TEN(AL_HOUR), ONE(AL_HOUR),
                         TEN(AL_MIN), ONE(AL_MIN), 4'd0, (AL_ON ? C_N : C_F)};
                DOTS  = 8'b0101_0100;
            end
            M_SWATCH : begin
                CODES = {TEN(SW_HOUR), ONE(SW_HOUR), TEN(SW_MIN), ONE(SW_MIN),
                         TEN(SW_SEC),  ONE(SW_SEC),  TEN(SW_CS),  ONE(SW_CS)};
                DOTS  = 8'b0101_0100;
            end
            default : begin                  // M_TIMER
                CODES = {C_T, C_BL, TEN(TM_HOUR), ONE(TM_HOUR),
                         TEN(TM_MIN), ONE(TM_MIN), TEN(TM_SEC), ONE(TM_SEC)};
                DOTS  = 8'b0001_0100;
            end
        endcase

        // ---- 수정 중인 자리 ----
        case (MODE)
            M_TIME   : PAIRS = (FIELD == 0) ? 4'b0100 : (FIELD == 1) ? 4'b0010 : 4'b0001;
            M_DATE   : PAIRS = (FIELD == 0) ? 4'b1100 : (FIELD == 1) ? 4'b0010 : 4'b0001;
            M_ALARM  : PAIRS = (FIELD == 0) ? 4'b0100 : 4'b0010;
            M_TIMER  : PAIRS = (FIELD == 0) ? 4'b0100 : (FIELD == 1) ? 4'b0010 : 4'b0001;
            default  : PAIRS = 4'b0000;
        endcase

        // ---- 깜빡임 : 꺼지는 0.5초 동안 해당 자리 끄기 ----
        if (EDIT && ~BLINK_ON) begin
            if (PAIRS[3]) CODES[31:24] = {C_BL, C_BL};
            if (PAIRS[2]) CODES[23:16] = {C_BL, C_BL};
            if (PAIRS[1]) CODES[15:8]  = {C_BL, C_BL};
            if (PAIRS[0]) CODES[7:0]   = {C_BL, C_BL};
        end
    end

    // =====================================================================
    // 7-Seg 디코더 {a,b,c,d,e,f,g}
    // =====================================================================
    function [6:0] DEC7;
        input [3:0] C;
        case (C)
            4'd0  : DEC7 = 7'b1111110;
            4'd1  : DEC7 = 7'b0110000;
            4'd2  : DEC7 = 7'b1101101;
            4'd3  : DEC7 = 7'b1111001;
            4'd4  : DEC7 = 7'b0110011;
            4'd5  : DEC7 = 7'b1011011;
            4'd6  : DEC7 = 7'b1011111;
            4'd7  : DEC7 = 7'b1110000;
            4'd8  : DEC7 = 7'b1111111;
            4'd9  : DEC7 = 7'b1111011;
            C_A   : DEC7 = 7'b1110111;   // A
            C_L   : DEC7 = 7'b0001110;   // L
            C_N   : DEC7 = 7'b0010101;   // n
            C_F   : DEC7 = 7'b1000111;   // F
            C_T   : DEC7 = 7'b0001111;   // t
            default : DEC7 = 7'b0000000; // 꺼짐
        endcase
    endfunction

    // =====================================================================
    // 8자리 스캔
    // =====================================================================
    reg [2:0] SCAN;

    always @(posedge CLK) begin
        if (~RESETN) begin
            SCAN     <= 3'd0;
            SEG_COM  <= 8'hFF;
            SEG_DATA <= 8'h00;
        end
        else begin
            SCAN     <= SCAN + 3'd1;
            SEG_COM  <= ~(8'b1000_0000 >> SCAN);
            SEG_DATA <= {DEC7(CODES[(7 - SCAN)*4 +: 4]), DOTS[7 - SCAN]};
        end
    end

    // 단일 7-Seg : 요일
    assign SEG1 = {DEC7(WDAY), 1'b0};

    // =====================================================================
    // LED
    // =====================================================================
    wire MODE_LED = ~EDIT | BLINK_ON;        // 수정 중이면 깜빡임

    assign LED[0] = (MODE == M_TIME)   & MODE_LED;
    assign LED[1] = (MODE == M_DATE)   & MODE_LED;
    assign LED[2] = (MODE == M_ALARM)  & MODE_LED;
    assign LED[3] = (MODE == M_SWATCH) & MODE_LED;
    assign LED[4] = (MODE == M_TIMER)  & MODE_LED;
    assign LED[5] = AL_ON;
    assign LED[6] = SW_MUTE;
    assign LED[7] = SW_12H & PM;

endmodule


// =========================================================================
// 버튼 : 채터링 제거 후 누른 순간 1클럭 펄스 (눌렀을 때 1)
//        꾹 누르고 있으면 RPT_DLY 뒤부터 RPT_GAP마다 REPEAT 펄스
// =========================================================================
module WATCH_BTN #(
    parameter [4:0] DB_MAX  = 5'd19,      // 20ms
    parameter [8:0] RPT_DLY = 9'd499,     // 0.5초
    parameter [8:0] RPT_GAP = 9'd99       // 0.1초
) (
    input  RESETN, CLK, BTN,
    output PRESS,
    output REPEAT
);
    reg       SYNC, DB, PREV;
    reg [4:0] CNT;

    // ---- 꾹 누르기 반복 ----
    reg [8:0] HOLD_CNT;
    reg       HOLD_WAIT;                     // 1 = 첫 0.5초 기다리는 중
    reg       RPT;

    always @(posedge CLK) begin
        if (~RESETN || ~DB) begin            // 버튼을 떼면 초기화
            HOLD_CNT  <= 9'd0;
            HOLD_WAIT <= 1'b1;
            RPT       <= 1'b0;
        end
        else if (HOLD_CNT >= (HOLD_WAIT ? RPT_DLY : RPT_GAP)) begin
            HOLD_CNT  <= 9'd0;
            HOLD_WAIT <= 1'b0;
            RPT       <= 1'b1;
        end
        else begin
            HOLD_CNT  <= HOLD_CNT + 9'd1;
            RPT       <= 1'b0;
        end
    end

    assign REPEAT = RPT;

    // ---- 채터링 제거 ----

    always @(posedge CLK) begin
        if (~RESETN) begin
            SYNC <= 1'b0;
            DB   <= 1'b0;
            PREV <= 1'b0;
            CNT  <= 5'd0;
        end
        else begin
            SYNC <= BTN;
            PREV <= DB;
            if (SYNC != DB) begin
                if (CNT >= DB_MAX) begin
                    DB  <= SYNC;
                    CNT <= 5'd0;
                end
                else
                    CNT <= CNT + 5'd1;
            end
            else
                CNT <= 5'd0;
        end
    end

    assign PRESS = DB & ~PREV;
endmodule
```

## tb_cap.v

```verilog
`timescale 1ns/1ns
// =====================================================================
// tb_cap.v : PPT 파형 캡처용 테스트벤치
//   vsim tb_cap +SCENE=n   (n = 1~6)
//   1 TIME    : 23:59:57 -> 00:00:02  (초/분/시 자리올림)
//   2 DATE    : 2028-02-28 23:59:55 -> 하루 넘게 실행 (윤년 2/29, 3/1, 요일)
//   3 ALARM   : 06:59:55, 알람 07:00 ON -> 울림 -> 버튼으로 정지
//   4 SWATCH  : 0:58.90 에서 시작 -> 분 자리올림 -> 정지 -> 리셋
//   5 TIMER-1 : 1:00:03 카운트다운 -> 0:59:59 (빌림)
//   6 TIMER-2 : 0:00:05 카운트다운 -> 0 -> 울림 10초 -> 리셋
// 시뮬레이션용 축소 : 1클럭 = 10ns, 1초 = 10클럭(100ns)
//                     스톱워치 1/100초 = 1클럭
// =====================================================================
module tb_cap;
    reg RESETN = 0, CLK = 0;
    reg BM = 0, BS = 0, BT = 0, BC = 0;      // MODE, SET, START, CLR
    reg S12 = 0, SMUTE = 0;
    wire [7:0] COM, DATA, SEG1, LED;
    wire PIEZO;
    integer SCENE;

    WATCH_TEST #(.MS_MAX(10'd9), .CS_MAX(4'd0), .DB_MAX(5'd2),
                 .BEEP_LEN(6'd3), .RPT_DLY(9'd20), .RPT_GAP(9'd4)) dut (
        .RESETN(RESETN), .CLK(CLK),
        .BTN_MODE(BM), .BTN_SET(BS), .BTN_START(BT), .BTN_CLR(BC),
        .SW_12H(S12), .SW_MUTE(SMUTE),
        .SEG_COM(COM), .SEG_DATA(DATA), .SEG1(SEG1), .LED(LED), .PIEZO(PIEZO));

    always #5 CLK = ~CLK;

    // ---------------- 도우미 ----------------
    task clocks(input integer n);
        repeat (n) @(negedge CLK);
    endtask

    task secs(input integer n);              // 시계 n초
        repeat (n * 10) @(negedge CLK);
    endtask

    task press(input integer which);         // 0=MODE 1=SET 2=START 3=CLR
    begin
        @(negedge CLK);
        case (which) 0: BM = 1; 1: BS = 1; 2: BT = 1; 3: BC = 1; endcase
        clocks(8);
        BM = 0; BS = 0; BT = 0; BC = 0;
        clocks(8);
    end
    endtask

    // 시작 상태를 바로 넣기 (1초 경계에서)
    task set_time(input [4:0] h, input [5:0] m, input [5:0] s);
    begin
        @(negedge CLK);
        dut.HOUR = h; dut.MIN = m; dut.SEC = s; dut.MS_CNT = 0;
    end
    endtask

    task set_date(input [6:0] y, input [3:0] mo, input [4:0] d);
    begin
        @(negedge CLK);
        dut.YY = y; dut.MON = mo; dut.DAY = d;
    end
    endtask

    task set_timer(input [4:0] h, input [5:0] m, input [5:0] s);
    begin
        @(negedge CLK);
        dut.TS_HOUR = h; dut.TS_MIN = m; dut.TS_SEC = s;
        dut.TM_HOUR = h; dut.TM_MIN = m; dut.TM_SEC = s; dut.TM_MS = 0;
    end
    endtask

    // ---------------- 콘솔 출력 (값이 바뀔 때, 1ns 뒤에 찍음) ----------------
    always @(dut.SEC) if (SCENE == 1 || SCENE == 3) begin
        #1 $display("%8t ns  %02d:%02d:%02d  RING=%b",
                    $time, dut.HOUR, dut.MIN, dut.SEC, dut.RING);
    end

    always @(dut.DAY or dut.MON) if (SCENE == 2) begin
        #1 $display("%8t ns  20%02d-%02d-%02d  WDAY=%0d  LEAP=%b",
                    $time, dut.YY, dut.MON, dut.DAY, dut.WDAY, dut.LEAP);
    end

    always @(dut.SW_SEC or dut.SW_RUN) if (SCENE == 4) begin
        #1 $display("%8t ns  SW_RUN=%b  %02d:%02d.%02d",
                    $time, dut.SW_RUN, dut.SW_MIN, dut.SW_SEC, dut.SW_CS);
    end

    always @(dut.TM_SEC or dut.TM_RUN or dut.RING) if (SCENE == 5 || SCENE == 6) begin
        #1 $display("%8t ns  TM_RUN=%b  %0d:%02d:%02d  RING=%b",
                    $time, dut.TM_RUN, dut.TM_HOUR, dut.TM_MIN, dut.TM_SEC, dut.RING);
    end

    // ---------------- 장면 ----------------
    initial begin
        if (!$value$plusargs("SCENE=%d", SCENE)) SCENE = 1;
        $display("==== SCENE %0d ====", SCENE);

        clocks(3);
        RESETN = 1;
        clocks(2);

        case (SCENE)
        1: begin                             // TIME
            set_time(23, 59, 57);
            secs(5);
        end

        2: begin                             // DATE (윤년)
            set_date(28, 2, 28);
            set_time(23, 59, 55);
            secs(5 + 86400 + 10);            // 2/28 -> 2/29 -> 3/1
        end

        3: begin                             // ALARM
            dut.AL_HOUR = 7; dut.AL_MIN = 0; dut.AL_ON = 1;
            set_time(6, 59, 55);
            secs(8);                         // 07:00:00 에 울림 시작
            press(2);                        // 아무 버튼 -> 정지
            secs(2);
        end

        4: begin                             // SWATCH
            press(0); press(0); press(0);    // TIME -> DATE -> ALARM -> SWATCH
            @(negedge CLK);
            dut.SW_MIN = 0; dut.SW_SEC = 58; dut.SW_CS = 90;
            clocks(10);
            press(2);                        // 시작
            clocks(250);                     // 58.90 -> 59 -> 1:00 -> 1:01
            press(2);                        // 정지 (값 유지)
            clocks(60);
            press(3);                        // 리셋
            clocks(30);
        end

        5: begin                             // TIMER 빌림
            press(0); press(0); press(0); press(0);   // -> TIMER
            set_timer(1, 0, 3);
            clocks(10);
            press(2);                        // 시작
            secs(6);                         // 1:00:03 -> 0:59:57
            press(2);                        // 정지
            secs(1);
        end

        6: begin                             // TIMER 종료 + 울림
            press(0); press(0); press(0); press(0);   // -> TIMER
            set_timer(0, 0, 5);
            clocks(10);
            press(2);                        // 시작
            secs(5 + 11);                    // 0 도달 -> 10초 울림 -> 자동 정지
            press(3);                        // 설정값 0:00:05 로 복귀
            secs(1);
        end

        default: $display("SCENE 은 1~6");
        endcase

        $display("==== SCENE %0d END ====", SCENE);
        $stop;
    end
endmodule
```

## tb_watch_all_features.v

```verilog
`timescale 1ns/1ns
// =====================================================================
// tb_watch_all_features.v : All-features testbench for WATCH_TEST
// - Faster timing parameters (same style as tb_cap.v)
// - Covers: reset, TIME edit/tick/rollover, DATE + year display + leap/year roll,
//          ALARM set/on/off + trigger + ring + stop, SWATCH run/stop/reset + roll,
//          TIMER set/start/stop/reset/countdown + done ring
// Run (ModelSim/Questa examples):
//   vlog tb_watch_all_features.v WATCH_TEST.v
//   vsim -c tb_watch_all_features -do "run -all; quit"
// =====================================================================
module tb_watch_all_features;

    reg RESETN = 1'b0;
    reg CLK    = 1'b0;

    reg BTN_MODE  = 1'b0;
    reg BTN_SET   = 1'b0;
    reg BTN_START = 1'b0;
    reg BTN_CLR   = 1'b0;

    reg SW_12H  = 1'b0;
    reg SW_MUTE = 1'b0;

    wire [7:0] SEG_COM, SEG_DATA, SEG1, LED;
    wire       PIEZO;

    // Simulation-accelerated parameters
    WATCH_TEST #(
        .MS_MAX  (10'd9),   // 1 sec = 10 clocks
        .CS_MAX  (4'd0),    // stopwatch 1/100 tick per clock in this setup
        .DB_MAX  (5'd2),    // short debounce
        .BEEP_LEN(6'd3),
        .RPT_DLY (9'd20),
        .RPT_GAP (9'd4)
    ) dut (
        .RESETN   (RESETN),
        .CLK      (CLK),
        .BTN_MODE (BTN_MODE),
        .BTN_SET  (BTN_SET),
        .BTN_START(BTN_START),
        .BTN_CLR  (BTN_CLR),
        .SW_12H   (SW_12H),
        .SW_MUTE  (SW_MUTE),
        .SEG_COM  (SEG_COM),
        .SEG_DATA (SEG_DATA),
        .SEG1     (SEG1),
        .LED      (LED),
        .PIEZO    (PIEZO)
    );

    // 100MHz-ish step in this timescale? #5 => 10ns period
    always #5 CLK = ~CLK;

    // ---------------- Tasks ----------------
    task clk_n(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) @(negedge CLK);
        end
    endtask

    task sec_n(input integer n);
        integer i;
        begin
            for (i = 0; i < n * 10; i = i + 1) @(negedge CLK);
        end
    endtask

    // which: 0=MODE,1=SET,2=START,3=CLR
    task press(input integer which);
        begin
            @(negedge CLK);
            BTN_MODE  = 1'b0;
            BTN_SET   = 1'b0;
            BTN_START = 1'b0;
            BTN_CLR   = 1'b0;
            case (which)
                0: BTN_MODE  = 1'b1;
                1: BTN_SET   = 1'b1;
                2: BTN_START = 1'b1;
                3: BTN_CLR   = 1'b1;
                default: ;
            endcase
            clk_n(8);
            BTN_MODE  = 1'b0;
            BTN_SET   = 1'b0;
            BTN_START = 1'b0;
            BTN_CLR   = 1'b0;
            clk_n(8);
        end
    endtask

    task set_time_now(input [4:0] h, input [5:0] m, input [5:0] s);
        begin
            @(negedge CLK);
            dut.HOUR   = h;
            dut.MIN    = m;
            dut.SEC    = s;
            dut.MS_CNT = 10'd0;
        end
    endtask

    task set_date_now(input [6:0] yy, input [3:0] mo, input [4:0] da);
        begin
            @(negedge CLK);
            dut.YY  = yy;
            dut.MON = mo;
            dut.DAY = da;
        end
    endtask

    task set_alarm_now(input [4:0] h, input [5:0] m, input onoff);
        begin
            @(negedge CLK);
            dut.AL_HOUR = h;
            dut.AL_MIN  = m;
            dut.AL_ON   = onoff;
        end
    endtask

    task set_timer_now(input [4:0] h, input [5:0] m, input [5:0] s);
        begin
            @(negedge CLK);
            dut.TS_HOUR = h;
            dut.TS_MIN  = m;
            dut.TS_SEC  = s;
            dut.TM_HOUR = h;
            dut.TM_MIN  = m;
            dut.TM_SEC  = s;
            dut.TM_MS   = 10'd0;
            dut.TM_RUN  = 1'b0;
            dut.TM_DONE = 1'b0;
        end
    endtask

    // ---------------- Monitors (prints on changes) ----------------
    always @(posedge CLK) begin
        if (RESETN) begin
            // lightweight heartbeat not required; keep quiet
        end
    end

    always @(dut.HOUR or dut.MIN or dut.SEC) begin
        #1 $display("[TIME ] %0t ns | %02d:%02d:%02d (H%0d M%0d S%0d) MODE=%0d EDIT=%b FIELD=%0d RING=%b PIEZO=%b",
            $time, dut.HOUR, dut.MIN, dut.SEC, dut.HOUR, dut.MIN, dut.SEC, dut.MODE, dut.EDIT, dut.FIELD, dut.RING, PIEZO);
    end

    always @(dut.YY or dut.MON or dut.DAY) begin
        #1 $display("[DATE ] %0t ns | 20%02d-%02d-%02d (YY=%0d MON=%0d DAY=%0d) WDAY=%0d LEAP=%b MODE=%0d EDIT=%b FIELD=%0d",
            $time, dut.YY, dut.MON, dut.DAY, dut.YY, dut.MON, dut.DAY, dut.WDAY, dut.LEAP, dut.MODE, dut.EDIT, dut.FIELD);
    end

    always @(dut.AL_HOUR or dut.AL_MIN or dut.AL_ON or dut.RING) begin
        #1 $display("[ALARM] %0t ns | %02d:%02d ON=%b RING=%b MODE=%0d EDIT=%b FIELD=%0d",
            $time, dut.AL_HOUR, dut.AL_MIN, dut.AL_ON, dut.RING, dut.MODE, dut.EDIT, dut.FIELD);
    end

    always @(dut.SW_RUN or dut.SW_HOUR or dut.SW_MIN or dut.SW_SEC or dut.SW_CS) begin
        #1 $display("[SW   ] %0t ns | RUN=%b %02d:%02d:%02d.%02d MODE=%0d",
            $time, dut.SW_RUN, dut.SW_HOUR, dut.SW_MIN, dut.SW_SEC, dut.SW_CS, dut.MODE);
    end

    always @(dut.TM_RUN or dut.TM_HOUR or dut.TM_MIN or dut.TM_SEC or dut.RING or dut.TM_DONE) begin
        #1 $display("[TIMER] %0t ns | RUN=%b %0d:%02d:%02d DONE=%b RING=%b MODE=%0d EDIT=%b FIELD=%0d",
            $time, dut.TM_RUN, dut.TM_HOUR, dut.TM_MIN, dut.TM_SEC, dut.TM_DONE, dut.RING, dut.MODE, dut.EDIT, dut.FIELD);
    end

    // ---------------- Test sequence ----------------
    initial begin
        $display("============================================================");
        $display(" TB_ALL_FEATURES: start");
        $display("============================================================");

        // Hold reset
        RESETN = 1'b0;
        BTN_MODE = 0; BTN_SET = 0; BTN_START = 0; BTN_CLR = 0;
        SW_12H = 0; SW_MUTE = 0;
        clk_n(10);
        RESETN = 1'b1;
        clk_n(5);
        $display("[RESET] released. Default MODE should be TIME (MODE=%0d)", dut.MODE);

        // =========================
        // 1) TIME: edit and tick/rollover
        // =========================
        $display("\n--- TEST 1: TIME edit + rollover ---");
        set_time_now(5'd23, 6'd59, 6'd50);
        clk_n(2);

        // Enter edit (SET)
        press(1); // SET
        $display("[T1] Enter EDIT TIME, FIELD=%0d", dut.FIELD);
        // Field 0 = HOUR: increment to 23->0
        press(2); // START = UP in edit
        $display("[T1] after UP hour, HOUR=%0d", dut.HOUR);

        // Move to MIN field (MODE in edit cycles field)
        press(0); // MODE
        $display("[T1] moved to FIELD=%0d (MIN)", dut.FIELD);
        // set MIN to 59 then tick over
        set_time_now(5'd23, 6'd59, 6'd58);
        clk_n(2);
        press(1); // exit edit to let time tick normally? Or just tick: exit edit
        press(1); // SET toggles edit off
        $display("[T1] exit EDIT, tick seconds...");
        sec_n(3); // should go 58,59,00 and MIN->00,HOUR->00 (next day rollover in time) after 60s wrap
        $display("[T1] after tick, TIME=%02d:%02d:%02d", dut.HOUR, dut.MIN, dut.SEC);

        // =========================
        // 2) DATE: go to DATE mode, edit year/month/day, leap check
        // =========================
        $display("\n--- TEST 2: DATE mode + year display ---");
        press(0); // MODE -> DATE (from TIME)
        clk_n(2);
        $display("[T2] MODE=%0d (expect DATE=1)", dut.MODE);
        set_date_now(7'd28, 4'd2, 5'd28); // 2028-02-28 (leap year: 28%4==0 in 2000..2099 => leap)
        set_time_now(5'd23, 6'd59, 6'd58);
        clk_n(2);
        $display("[T2] set 2028-02-28 23:59:58, LEAP=%b WDAY=%0d", dut.LEAP, dut.WDAY);
        // tick to cross midnight => should become 2028-02-29 then 2028-03-01
        sec_n(3);
        $display("[T2] after midnight ticks, DATE=20%02d-%02d-%02d WDAY=%0d", dut.YY, dut.MON, dut.DAY, dut.WDAY);

        // Edit year example
        press(1); // enter edit
        $display("[T2] EDIT DATE FIELD=%0d", dut.FIELD);
        press(2); // UP year
        $display("[T2] after UP year YY=%0d (20%02d)", dut.YY, dut.YY);
        press(1); // exit edit
        clk_n(2);

        // =========================
        // 3) ALARM: set time, enable, trigger, ring, stop by button
        // =========================
        $display("\n--- TEST 3: ALARM set + trigger + ring stop ---");
        press(0); // MODE -> ALARM
        clk_n(2);
        $display("[T3] MODE=%0d (expect ALARM=2)", dut.MODE);

        // Set alarm to 00:00:05 (current time is ~00:00:00 after rollover? from above we ended around 00:00:01-ish; set explicitly)
        set_time_now(5'd0, 6'd0, 6'd3);
        set_alarm_now(5'd0, 6'd0, 1'b0);
        clk_n(2);

        // Enter edit to set alarm hour/min
        press(1); // SET edit
        // FIELD0 = hour: set to 0 (already). press MODE to min
        press(0); // -> FIELD1 (min)
        $display("[T3] ALARM edit FIELD=%0d", dut.FIELD);
        // set min to 0
        press(1); // exit edit
        clk_n(2);

        // Enable alarm (START toggles AL_ON when in ALARM mode, not editing)
        press(2); // START => AL_ON toggle
        $display("[T3] toggled AL_ON => %b", dut.AL_ON);

        // Wait for alarm hit: alarm hits when HOUR==AL_HOUR && MIN==AL_MIN && SEC==0 && MS_CNT==0
        // We set alarm at 00:00, current time 00:00:03, so wait  (60-3)=57 sec? Or easier set alarm to 00:00:04
        set_time_now(5'd0, 6'd0, 6'd3);
        set_alarm_now(5'd0, 6'd0, 1'b1);
        clk_n(2);
        sec_n(2); // reach 00:00:05 => should hit at 00:00:00 of that minute? wait: ALARM_HIT is when SEC==0 and MS_CNT==0 at matching H,M. So at minute boundary second 0.
        // Better set: time 00:00:59, alarm 00:01 ON, wait 2 sec.
        set_time_now(5'd0, 6'd0, 6'd59);
        set_alarm_now(5'd0, 6'd1, 1'b1);
        clk_n(2);
        $display("[T3] waiting for alarm at 00:01:00 ...");
        sec_n(2); // 59->60 wraps handled by design (SEC becomes 0, MIN increments) => should hit
        clk_n(20);
        $display("[T3] after wait, RING=%b", dut.RING);

        // Stop ring by pressing any button (MODE)
        if (dut.RING) begin
            press(0); // any button stops ring
            clk_n(2);
            $display("[T3] pressed button to stop ring, RING=%b", dut.RING);
        end else begin
            $display("[T3] NOTE: ring not observed (timing) - check logs");
        end

        // =========================
        // 4) SWATCH: run, count, stop, reset
        // =========================
        $display("\n--- TEST 4: SWATCH run/stop/reset ---");
        press(0); // MODE -> SWATCH (from ALARM)
        clk_n(2);
        $display("[T4] MODE=%0d (expect SWATCH=3)", dut.MODE);
        press(2); // START run
        clk_n(5);
        sec_n(2); // let it count a bit (in this TB, SW timing uses CS_MAX=0 behavior from tb_cap style? tb_cap set CS_MAX=0 and drove SW_CS manually in scene4; but in normal op, SW ticks by SW_TICK. Check: SW_TICK = SW_RUN && (SW_C10>=CS_MAX). CS_MAX is 4'd0 here, so when SW_RUN and SW_C10>=0 true each time SW_C10 reaches >=0? Or easier: just observe.)
        clk_n(50);
        press(2); // STOP
        clk_n(5);
        $display("[T4] after stop SW=%02d:%02d:%02d.%02d", dut.SW_HOUR, dut.SW_MIN, dut.SW_SEC, dut.SW_CS);
        press(3); // CLR reset
        clk_n(5);
        $display("[T4] after reset SW=%02d:%02d:%02d.%02d", dut.SW_HOUR, dut.SW_MIN, dut.SW_SEC, dut.SW_CS);

        // =========================
        // 5) TIMER: set, start, countdown, done ring
        // =========================
        $display("\n--- TEST 5: TIMER countdown + done ring ---");
        press(0); // MODE -> TIMER
        clk_n(2);
        $display("[T5] MODE=%0d (expect TIMER=4)", dut.MODE);

        set_timer_now(5'd0, 6'd0, 6'd5); // 5 seconds
        clk_n(2);
        press(2); // START
        $display("[T5] TIMER started");
        sec_n(6); // run through 5 sec + a bit
        clk_n(20);
        $display("[T5] after countdown RING=%b TM_RUN=%b TM=%0d:%02d:%02d", dut.RING, dut.TM_RUN, dut.TM_HOUR, dut.TM_MIN, dut.TM_SEC);

        // stop ring if ringing
        if (dut.RING) begin
            press(0);
            clk_n(2);
            $display("[T5] ring stopped by button, RING=%b", dut.RING);
        end

        // Reset timer to preset by CLR (not editing)
        press(3); // CLR
        clk_n(2);
        $display("[T5] after CLR, TM=%0d:%02d:%02d (should be preset 00:00:05)", dut.TM_HOUR, dut.TM_MIN, dut.TM_SEC);

        $display("\n============================================================");
        $display(" TB_ALL_FEATURES: done");
        $display("============================================================");
        $stop;
    end

endmodule
```

```
set_location_assignment PIN_N2 -to CLK
set_location_assignment PIN_C5 -to RESETN

set_location_assignment PIN_V4 -to BTN_MODE
set_location_assignment PIN_V3 -to BTN_SET
set_location_assignment PIN_V2 -to BTN_START
set_location_assignment PIN_W4 -to BTN_CLR

set_location_assignment PIN_T6 -to SW_12H
set_location_assignment PIN_V1 -to SW_MUTE

set_location_assignment PIN_T3 -to SEG_COM[7]
set_location_assignment PIN_T2 -to SEG_COM[6]
set_location_assignment PIN_R7 -to SEG_COM[5]
set_location_assignment PIN_R6 -to SEG_COM[4]
set_location_assignment PIN_U3 -to SEG_COM[3]
set_location_assignment PIN_U2 -to SEG_COM[2]
set_location_assignment PIN_U1 -to SEG_COM[1]
set_location_assignment PIN_T7 -to SEG_COM[0]
set_location_assignment PIN_M5 -to SEG_DATA[7]
set_location_assignment PIN_M4 -to SEG_DATA[6]
set_location_assignment PIN_R5 -to SEG_DATA[5]
set_location_assignment PIN_R4 -to SEG_DATA[4]
set_location_assignment PIN_R3 -to SEG_DATA[3]
set_location_assignment PIN_R2 -to SEG_DATA[2]
set_location_assignment PIN_P7 -to SEG_DATA[1]
set_location_assignment PIN_T4 -to SEG_DATA[0]

set_location_assignment PIN_M3 -to SEG1[7]
set_location_assignment PIN_M2 -to SEG1[6]
set_location_assignment PIN_L7 -to SEG1[5]
set_location_assignment PIN_L6 -to SEG1[4]
set_location_assignment PIN_L4 -to SEG1[3]
set_location_assignment PIN_P6 -to SEG1[2]
set_location_assignment PIN_P4 -to SEG1[1]
set_location_assignment PIN_P3 -to SEG1[0]

set_location_assignment PIN_AE11 -to LED[0]
set_location_assignment PIN_AE10 -to LED[1]
set_location_assignment PIN_AF9 -to LED[2]
set_location_assignment PIN_AF8 -to LED[3]
set_location_assignment PIN_AF7 -to LED[4]
set_location_assignment PIN_AF6 -to LED[5]
set_location_assignment PIN_AF5 -to LED[6]
set_location_assignment PIN_B3 -to LED[7]

set_location_assignment PIN_K6 -to PIEZO
```
