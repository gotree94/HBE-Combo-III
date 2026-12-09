// ============================================================================
// DOOR_LOCK_TB.V  -  DOOR_LOCK 테스트벤치 (ModelSim)
//
//  시나리오
//   1) 대기 화면 확인                       : VFD "ENTER PASSWORD"
//   2) 틀린 암호 입력 후 SW9                 : ALARM, 비프, LED 점멸, VFD "PASSWORD WRONG!!"
//   3) 경고 중 SW10 으로 입력 클리어
//   4) 경고 중 올바른 암호 재입력 후 SW9      : 경고 해제, 모터 왼쪽/오른쪽, 도-미-솔, VFD "DOOR OPEN!!!!"
//   5) 대기 상태에서 올바른 암호 입력         : 바로 문 열림 + LED 입력 표시 확인
//
//  빠른 시뮬레이션(+define+FAST)
//   - 1ms tick 을 20us 로 단축 (CLK_TICK 의 CLK_HZ = 1MHz)
//   - 모터 1바퀴 = 8스텝
//   실제 타이밍(50MHz/1ms tick/200스텝)으로 돌리려면 FAST 를 빼고 컴파일 (시간이 오래 걸림)
// ============================================================================
`timescale 1ns/1ps

module DOOR_LOCK_TB;

`ifdef FAST
    localparam integer TICK_NS = 20000;       // 1 tick = 20us
`else
    localparam integer TICK_NS = 1000000;     // 1 tick = 1ms
`endif

    reg         CLK2;
    reg         RESETN;
    reg  [10:1] SW;
    reg  [8:1]  BUS_SW;
    wire [16:1] LED;
    wire        PIEZO;
    wire        STEP_A, STEP_B, STEP_AN, STEP_BN;
    wire        VFD_RS, VFD_RW, VFD_E;
    wire [7:0]  VFD_D;

    DOOR_LOCK dut
    (
        .CLK2(CLK2), .RESETN(RESETN), .SW(SW), .BUS_SW(BUS_SW),
        .LED(LED), .PIEZO(PIEZO),
        .STEP_A(STEP_A), .STEP_B(STEP_B), .STEP_AN(STEP_AN), .STEP_BN(STEP_BN),
        .VFD_RS(VFD_RS), .VFD_RW(VFD_RW), .VFD_E(VFD_E), .VFD_D(VFD_D)
    );

`ifdef FAST
    defparam dut.U_TICK.CLK_HZ            = 1_000_000;
    defparam dut.U_MOTOR.STEPS_PER_REV    = 8;
`endif

    // ------------------------------------------------------------------
    // 50MHz 클럭
    // ------------------------------------------------------------------
    initial CLK2 = 1'b0;
    always  #10 CLK2 = ~CLK2;

    // ------------------------------------------------------------------
    // VFD 출력 문자 캡처 : E 하강 엣지에서 RS=1 이면 문자 쉬프트, CLEAR(0x01) 이면 지움
    // ------------------------------------------------------------------
    reg [127:0] VFD_LINE;
    initial VFD_LINE = 128'd0;

    always @(negedge VFD_E) begin
        if (RESETN === 1'b1) begin
            if (VFD_RS === 1'b1 && VFD_RW === 1'b0)
                VFD_LINE <= {VFD_LINE[119:0], VFD_D};
            else if (VFD_RS === 1'b0 && VFD_D === 8'h01)
                VFD_LINE <= 128'd0;
        end
    end

    // ------------------------------------------------------------------
    // 모니터 : 피에조 에지 수, 스텝모터 코일 변화 수
    // ------------------------------------------------------------------
    integer PZ_CNT;
    initial PZ_CNT = 0;
    always @(posedge PIEZO) PZ_CNT = PZ_CNT + 1;

    integer     STEP_CHG;
    reg  [3:0]  COIL_PREV;
    wire [3:0]  COIL = {STEP_A, STEP_B, STEP_AN, STEP_BN};
    initial begin
        STEP_CHG  = 0;
        COIL_PREV = 4'b0000;
    end
    always @(posedge CLK2) begin
        COIL_PREV <= COIL;
        if (RESETN && COIL !== COIL_PREV)
            STEP_CHG = STEP_CHG + 1;
    end

    // ------------------------------------------------------------------
    // 검사 / 보조 태스크
    // ------------------------------------------------------------------
    integer PASS_CNT, FAIL_CNT;
    initial begin
        PASS_CNT = 0;
        FAIL_CNT = 0;
    end

    task check;
        input        cond;
        input [8*64-1:0] name;
        begin
            if (cond) begin
                PASS_CNT = PASS_CNT + 1;
                $display("[PASS] %0t  %0s", $time, name);
            end
            else begin
                FAIL_CNT = FAIL_CNT + 1;
                $display("[FAIL] %0t  %0s", $time, name);
            end
        end
    endtask

    task wait_ticks;
        input integer n;
        begin
            repeat (n) #(TICK_NS);
        end
    endtask

    // 택트 스위치 누르기 (짧은 바운스 포함 -> 10 tick 이상 유지 -> 떼기)
    task press;
        input integer n;
        begin
            SW[n] = 1'b0;  #(TICK_NS/20);
            SW[n] = 1'b1;  #(TICK_NS/20);
            SW[n] = 1'b0;  #(TICK_NS/20);
            SW[n] = 1'b1;  #(TICK_NS/20);
            SW[n] = 1'b0;  #(TICK_NS*15);       // 확실히 눌림 유지
            SW[n] = 1'b1;  #(TICK_NS/20);       // 뗄 때 바운스
            SW[n] = 1'b0;  #(TICK_NS/20);
            SW[n] = 1'b1;  #(TICK_NS*15);
        end
    endtask

    // 비밀번호 BUS_SW = 10101010 (BUS_SW8,6,4,2 = 1)  ->  SW2, SW4, SW6, SW8 을 눌러야 일치
    task enter_correct;
        begin
            press(2); press(4); press(6); press(8);
        end
    endtask

    // ------------------------------------------------------------------
    // 무한 대기 방지
    // ------------------------------------------------------------------
    initial begin
        #(TICK_NS * 30000);
        $display("[TIMEOUT] 시뮬레이션이 끝나지 않아 중단합니다.");
        $stop;
    end

    // ------------------------------------------------------------------
    // 메인 시나리오
    // ------------------------------------------------------------------
    initial begin
        SW     = 10'h3FF;                 // 택트 스위치 평소 1
        BUS_SW = 8'b10101010;             // 비밀번호
        RESETN = 1'b0;
        #200;
        RESETN = 1'b1;

        // ---- 1) 전원 투입 후 VFD 초기화/대기 화면 -------------------------
        wait_ticks(200);
        check(VFD_LINE == "ENTER PASSWORD  ", "1) VFD 대기 화면 ENTER PASSWORD");
        check(dut.U_FSM.STATE == 2'd0,         "1) FSM IDLE");

        // ---- 2) 틀린 암호 : SW1, SW3 -> SW9 -------------------------------
        press(1); press(3);
        check(dut.ENTERED == 8'b00000101,      "2) 입력값 저장 (SW1,SW3)");
        check(dut.COUNT   == 4'd2,             "2) 입력 횟수 2");
        PZ_CNT = 0;
        press(9);
        wait_ticks(200);
        check(dut.ALARM == 1'b1,               "2) 불일치 -> ALARM");
        check(VFD_LINE == "PASSWORD WRONG!!",  "2) VFD PASSWORD WRONG!!");
        check(dut.ENTERED == 8'h00,            "2) 불일치 후 입력 자동 초기화");
        wait (LED === 16'hFFFF);
        check(1'b1,                            "2) LED 전체 점멸 (전체 ON 확인)");
        wait_ticks(300);
        check(PZ_CNT > 0,                      "2) 경고 비프 출력");

        // ---- 3) SW10 으로 입력 클리어 --------------------------------------
        press(2);
        check(dut.ENTERED == 8'b00000010,      "3) SW2 입력");
        press(10);
        check(dut.ENTERED == 8'h00 && dut.COUNT == 4'd0, "3) SW10 입력 클리어");
        check(dut.ALARM == 1'b1,               "3) 클리어해도 경고 유지");

        // ---- 4) 경고 중 올바른 암호 재입력 -> 문 열림 ------------------------
        enter_correct;
        check(dut.ENTERED == 8'b10101010,      "4) 올바른 암호 입력값 10101010");
        PZ_CNT   = 0;
        STEP_CHG = 0;
        press(9);
        wait (dut.U_FSM.STATE == 2'd2);
        #100;
        check(dut.ALARM == 1'b0,               "4) 일치 -> 경고 해제");
        wait_ticks(200);
        check(VFD_LINE == "DOOR OPEN!!!!   ",  "4) VFD DOOR OPEN!!!!");
        wait (dut.U_FSM.STATE == 2'd0);
        wait_ticks(5);
        check(STEP_CHG == 2*dut.U_MOTOR.STEPS_PER_REV + 1, "4) 모터 왼쪽 1바퀴 + 오른쪽 1바퀴");
        check(COIL == 4'b0000,                 "4) 모터 정지 후 코일 OFF");
        check(PZ_CNT > 0,                      "4) 도-미-솔 출력");
        wait_ticks(200);
        check(VFD_LINE == "ENTER PASSWORD  ",  "4) 문 열림 후 대기 화면 복귀");
        check(dut.ENTERED == 8'h00,            "4) 문 열림 후 입력 초기화");

        // ---- 5) 대기 상태에서 올바른 암호 -> 문 열림, LED 입력 표시 -------------
        press(2);
        check(LED[8:1]  == 8'b00000010,        "5) LED1~8 입력 키 표시");
        check(LED[16:9] == 8'b00000001,        "5) LED9~16 입력 횟수 막대(1)");
        press(4); press(6); press(8);
        check(LED[16:9] == 8'b00001111,        "5) 입력 횟수 막대(4)");
        STEP_CHG = 0;
        press(9);
        wait (dut.U_FSM.STATE == 2'd2);
        wait (dut.U_FSM.STATE == 2'd0);
        wait_ticks(5);
        check(STEP_CHG == 2*dut.U_MOTOR.STEPS_PER_REV + 1, "5) 대기 상태에서도 문 열림 동작");

        // ---- 결과 -----------------------------------------------------------
        $display("==================================================");
        $display(" PASS = %0d , FAIL = %0d", PASS_CNT, FAIL_CNT);
        $display("==================================================");
        $stop;
    end

endmodule
