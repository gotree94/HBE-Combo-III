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