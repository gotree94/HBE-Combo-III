# PIEZO

## PIN MAP

```
set_location_assignment PIN_N2 -to clk
set_location_assignment PIN_V4 -to key[0]
set_location_assignment PIN_V3 -to key[1]
set_location_assignment PIN_V2 -to key[2]
set_location_assignment PIN_W4 -to key[3]
set_location_assignment PIN_W3 -to key[4]
set_location_assignment PIN_W2 -to key[5]
set_location_assignment PIN_K6 -to piezo
set_location_assignment PIN_C5 -to RESETN
```

## Verilog


```verilog
// CH3_PIEZO.V

module CH3_PIEZO(RESETN, CLK, PIEZO);
    input  RESETN, CLK;
    output PIEZO;

    reg BUFF;
    integer CNT_SOUND;

    always @(posedge CLK) begin
        if (~RESETN) begin
            BUFF = 1'b0;
            CNT_SOUND = 0;
        end
        else begin
            if (CNT_SOUND >= 190) begin
                CNT_SOUND = 0;
                BUFF = ~BUFF;
            end
            else
                CNT_SOUND = CNT_SOUND + 1;
        end
    end

    assign PIEZO = BUFF;

endmodule
```

```verilog
// CH3_PIEZO_EX.V

module CH3_PIEZO_EX(RESETN, CLK, KEY, PIEZO);
    input  RESETN, CLK;
    input  [7:0] KEY;
    output PIEZO;

    reg BUFF;
    integer CNT_SOUND;
    integer LIMIT;

    always @(KEY) begin
        case (KEY)
            8'b10000000 : LIMIT = 190;  // DO
            8'b01000000 : LIMIT = 169;  // RE
            8'b00100000 : LIMIT = 151;  // MI
            8'b00010000 : LIMIT = 142;  // FA
            8'b00001000 : LIMIT = 127;  // SOL
            8'b00000100 : LIMIT = 113;  // LA
            8'b00000010 : LIMIT = 100;  // SI
            8'b00000001 : LIMIT = 95;   // HIGH DO
            default     : LIMIT = 0;
        endcase
    end

    always @(posedge CLK) begin
        if (~RESETN) begin
            BUFF = 1'b0;
            CNT_SOUND = 0;
        end
        else begin
            if (CNT_SOUND >= LIMIT) begin
                CNT_SOUND = 0;
                BUFF = ~BUFF;
            end
            else
                CNT_SOUND = CNT_SOUND + 1;
        end
    end

    assign PIEZO = BUFF;

endmodule
```

---

```verilog
// CH3_PIEZO_EX.V - Multi-song demo (Altera Cyclone II)
// 전원 ON -> 마리오 자동 연주 / KEY[7:3]으로 곡 선택

module CH3_PIEZO_EX(RESETN, CLK, KEY, PIEZO);
    input  RESETN, CLK;
    input  [7:0] KEY;
    output PIEZO;

    // CLK = 100kHz 가정. UNIT = 16분음표 1개의 클럭 수(작을수록 빠름)
    parameter UNIT = 8333;

    // ---- 음 높이: LIMIT = CLK/(2*주파수) - 1 ---------------------------
    localparam [8:0] R  = 9'd0;     // 쉼표
    localparam [8:0] G3 = 9'd254;
    localparam [8:0] C4 = 9'd190;
    localparam [8:0] D4 = 9'd169;
    localparam [8:0] E4 = 9'd151;
    localparam [8:0] F4 = 9'd142;
    localparam [8:0] G4 = 9'd127;
    localparam [8:0] A4 = 9'd113;
    localparam [8:0] AS4= 9'd106;   // A#4
    localparam [8:0] B4 = 9'd100;
    localparam [8:0] C5 = 9'd95;
    localparam [8:0] D5 = 9'd84;
    localparam [8:0] E5 = 9'd75;
    localparam [8:0] F5 = 9'd71;
    localparam [8:0] G5 = 9'd63;
    localparam [8:0] A5 = 9'd56;

    // ---- 음 길이 (단위: 16분음표). 4 = 4분음표, 8 = 2분음표 ------------
    localparam [3:0] L1 = 4'd1, L2 = 4'd2, L3 = 4'd3,
                     L4 = 4'd4, L6 = 4'd6, L8 = 4'd8;

    // ---- 악보 ROM: 한 음표 = {음높이(9bit), 길이(4bit)} = 13bit ---------
    // 0: 슈퍼마리오 (31음표)
    localparam LAST0 = 30;
    localparam [(LAST0+1)*13-1:0] ROM0 = {
        {E5,L2},{E5,L2},{R,L2},{E5,L2},{R,L2},{C5,L2},{E5,L2},{R,L2},
        {G5,L4},{R,L4},{G4,L4},{R,L4},
        {C5,L6},{G4,L6},{E4,L6},
        {A4,L4},{B4,L4},{AS4,L2},{A4,L4},
        {G4,L3},{E5,L3},{G5,L3},
        {A5,L4},{F5,L2},{G5,L4},{R,L2},
        {E5,L4},{C5,L2},{D5,L2},{B4,L6},
        {R,L4} };

    // 1: 학교종이 땡땡땡 (25음표)
    localparam LAST1 = 24;
    localparam [(LAST1+1)*13-1:0] ROM1 = {
        {G4,L4},{G4,L4},{A4,L4},{A4,L4},{G4,L4},{G4,L4},{E4,L8},
        {G4,L4},{G4,L4},{E4,L4},{E4,L4},{D4,L8},
        {G4,L4},{G4,L4},{A4,L4},{A4,L4},{G4,L4},{G4,L4},{E4,L8},
        {G4,L4},{E4,L4},{D4,L4},{E4,L4},{C4,L8},
        {R,L4} };

    // 2: 반짝반짝 작은 별 (43음표)
    localparam LAST2 = 42;
    localparam [(LAST2+1)*13-1:0] ROM2 = {
        {C4,L4},{C4,L4},{G4,L4},{G4,L4},{A4,L4},{A4,L4},{G4,L8},
        {F4,L4},{F4,L4},{E4,L4},{E4,L4},{D4,L4},{D4,L4},{C4,L8},
        {G4,L4},{G4,L4},{F4,L4},{F4,L4},{E4,L4},{E4,L4},{D4,L8},
        {G4,L4},{G4,L4},{F4,L4},{F4,L4},{E4,L4},{E4,L4},{D4,L8},
        {C4,L4},{C4,L4},{G4,L4},{G4,L4},{A4,L4},{A4,L4},{G4,L8},
        {F4,L4},{F4,L4},{E4,L4},{E4,L4},{D4,L4},{D4,L4},{C4,L8},
        {R,L4} };

    // 3: 환희의 송가 (31음표)
    localparam LAST3 = 30;
    localparam [(LAST3+1)*13-1:0] ROM3 = {
        {E4,L4},{E4,L4},{F4,L4},{G4,L4},{G4,L4},{F4,L4},{E4,L4},{D4,L4},
        {C4,L4},{C4,L4},{D4,L4},{E4,L4},{E4,L6},{D4,L2},{D4,L8},
        {E4,L4},{E4,L4},{F4,L4},{G4,L4},{G4,L4},{F4,L4},{E4,L4},{D4,L4},
        {C4,L4},{C4,L4},{D4,L4},{E4,L4},{D4,L6},{C4,L2},{C4,L8},
        {R,L4} };

    // 4: 생일 축하 노래 (26음표)
    localparam LAST4 = 25;
    localparam [(LAST4+1)*13-1:0] ROM4 = {
        {G4,L3},{G4,L1},{A4,L4},{G4,L4},{C5,L4},{B4,L8},
        {G4,L3},{G4,L1},{A4,L4},{G4,L4},{D5,L4},{C5,L8},
        {G4,L3},{G4,L1},{G5,L4},{E5,L4},{C5,L4},{B4,L4},{A4,L4},
        {F5,L3},{F5,L1},{E5,L4},{C5,L4},{D5,L4},{C5,L8},
        {R,L4} };

    // 5: 테트리스 테마 (38음표) - 4마디 A 악절 + 4마디 B 악절
    localparam LAST5 = 37;
    localparam [(LAST5+1)*13-1:0] ROM5 = {
        // A 악절
        {E5,L4},{B4,L2},{C5,L2},{D5,L4},{C5,L2},{B4,L2},
        {A4,L4},{A4,L2},{C5,L2},{E5,L4},{D5,L2},{C5,L2},
        {B4,L6},{C5,L2},{D5,L4},{E5,L4},
        {C5,L4},{A4,L4},{A4,L8},
        // B 악절
        {D5,L6},{F5,L2},{A5,L4},{G5,L2},{F5,L2},
        {E5,L6},{C5,L2},{E5,L4},{D5,L2},{C5,L2},
        {B4,L4},{B4,L2},{C5,L2},{D5,L4},{E5,L4},
        {C5,L4},{A4,L4},{A4,L8},
        {R,L4} };

    // ---- 시퀀서 -------------------------------------------------------
    reg  [2:0]  SONG;     // 현재 곡
    reg  [5:0]  IDX;      // 현재 음표 번호
    reg  [13:0] TICK;     // 단위시간 카운터
    reg  [3:0]  UCNT;     // 음표 내 경과 단위
    reg  [5:0]  LAST;     // 현재 곡의 마지막 음표 번호
    reg  [12:0] ENT;      // 현재 음표 {음높이, 길이}

    always @(SONG or IDX) begin
        case (SONG)
            3'd0: begin LAST = LAST0; ENT = ROM0[(LAST0-IDX)*13 +: 13]; end
            3'd1: begin LAST = LAST1; ENT = ROM1[(LAST1-IDX)*13 +: 13]; end
            3'd2: begin LAST = LAST2; ENT = ROM2[(LAST2-IDX)*13 +: 13]; end
            3'd3: begin LAST = LAST3; ENT = ROM3[(LAST3-IDX)*13 +: 13]; end
            3'd4: begin LAST = LAST4; ENT = ROM4[(LAST4-IDX)*13 +: 13]; end
            3'd5: begin LAST = LAST5; ENT = ROM5[(LAST5-IDX)*13 +: 13]; end
            default: begin LAST = LAST0; ENT = ROM0[(LAST0-IDX)*13 +: 13]; end
        endcase
    end

    wire [8:0] NOTE = ENT[12:4];
    wire [3:0] DUR  = ENT[3:0];

    always @(posedge CLK) begin
        if (~RESETN) begin
            SONG <= 3'd0;  IDX <= 6'd0;  TICK <= 14'd0;  UCNT <= 4'd0;
        end
        // KEY로 곡 선택: 다른 곡이면 그 곡의 처음부터 시작
        else if (KEY[7] && SONG != 3'd0) begin
            SONG <= 3'd0; IDX <= 6'd0; TICK <= 14'd0; UCNT <= 4'd0;
        end
        else if (KEY[6] && SONG != 3'd1) begin
            SONG <= 3'd1; IDX <= 6'd0; TICK <= 14'd0; UCNT <= 4'd0;
        end
        else if (KEY[5] && SONG != 3'd2) begin
            SONG <= 3'd2; IDX <= 6'd0; TICK <= 14'd0; UCNT <= 4'd0;
        end
        else if (KEY[4] && SONG != 3'd3) begin
            SONG <= 3'd3; IDX <= 6'd0; TICK <= 14'd0; UCNT <= 4'd0;
        end
        else if (KEY[3] && SONG != 3'd4) begin
            SONG <= 3'd4; IDX <= 6'd0; TICK <= 14'd0; UCNT <= 4'd0;
        end
        else if (KEY[2] && SONG != 3'd5) begin
            SONG <= 3'd5; IDX <= 6'd0; TICK <= 14'd0; UCNT <= 4'd0;
        end
        else if (TICK >= UNIT - 1) begin
            TICK <= 14'd0;
            if (UCNT >= DUR - 1) begin
                UCNT <= 4'd0;
                IDX  <= (IDX >= LAST) ? 6'd0 : IDX + 6'd1;   // 끝나면 반복
            end
            else
                UCNT <= UCNT + 4'd1;
        end
        else
            TICK <= TICK + 14'd1;
    end

    // 음표 끝 1/4 단위는 무음 -> 같은 음이 연속되어도 구분됨
    wire GATE = ~((UCNT == DUR - 1) && (TICK > (UNIT - UNIT/4)));
    wire [8:0] LIMIT = GATE ? NOTE : 9'd0;

    // ---- 음 발생기 ----------------------------------------------------
    reg       BUFF;
    reg [8:0] CNT_SOUND;

    always @(posedge CLK) begin
        if (~RESETN || LIMIT == 9'd0) begin
            BUFF      <= 1'b0;
            CNT_SOUND <= 9'd0;
        end
        else if (CNT_SOUND >= LIMIT) begin
            CNT_SOUND <= 9'd0;
            BUFF      <= ~BUFF;
        end
        else
            CNT_SOUND <= CNT_SOUND + 9'd1;
    end

    assign PIEZO = BUFF;

endmodule
```

