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