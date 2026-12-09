`timescale 1ns / 1ps

module tb_alu_top;

    reg        clk;
    reg        rst_n;
    reg  [3:0] A;
    reg  [3:0] B;
    reg        CARRYIN;
    reg  [5:0] SEL;
    reg        prev_on_off;
    reg        SW10;
    reg        PARITY_EN;
    reg        PARITY_MODE;
    reg        tx_start;

    wire [3:0] Z;
    //wire [3:0] LED;
    wire [1:0] SEG_COM;
    wire [7:0] SEG_DATA;
    wire       UART_TX;
    wire       uart_busy;

    alu2 #(
        .CLK_FREQ(1_000_000),
        .BAUD_RATE(100_000)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .A(A),
        .B(B),
        .CARRYIN(CARRYIN),
        .SEL(SEL),
        .prev_on_off(prev_on_off),
        .SW10(SW10),
        .PARITY_EN(PARITY_EN),
        .PARITY_MODE(PARITY_MODE),
        .tx_start(tx_start),
        .Z(Z),
        //.LED(LED),
        .SEG_COM(SEG_COM),
        .SEG_DATA(SEG_DATA),
        .UART_TX(UART_TX),
        .uart_busy(uart_busy)
    );

    // 50MHz 클럭 생성 (주기 20ns)
    initial begin
        clk = 1'b0;
        forever #10 clk = ~clk;
    end

    task apply_and_trigger;
        input [3:0] t_a;
        input [3:0] t_b;
        input       t_cin;
        input [5:0] t_sel;
        input       t_prev;
        input       t_sw10;
        begin
            @(posedge clk);
            A           <= t_a;
            B           <= t_b;
            CARRYIN     <= t_cin;
            SEL         <= t_sel;
            prev_on_off <= t_prev;
            SW10        <= t_sw10;
            tx_start    <= 1'b1;

            @(posedge clk);
            tx_start <= 1'b0;

            @(posedge clk);
            #1;
            //$display("[%0t ns] A=%h B=%h Cin=%b SEL=%b prev=%b SW10=%b -> Z=%h LED=%h",
            //         $time, A, B, CARRYIN, SEL, prev_on_off, SW10, Z, LED);
				$display("[%0t ns] A=%h B=%h Cin=%b SEL=%b prev=%b SW10=%b -> Z=%h",
                     $time, A, B, CARRYIN, SEL, prev_on_off, SW10, Z);							

            // UART 프레임 송신 완료 대기
            wait (!uart_busy);
            #100;
        end
    endtask

    initial begin
        rst_n       = 1'b0;
        A           = 4'd0;
        B           = 4'd0;
        CARRYIN     = 1'b0;
        SEL         = 6'd0;
        prev_on_off = 1'b0;
        SW10        = 1'b0;
        PARITY_EN   = 1'b0;
        PARITY_MODE = 1'b0;
        tx_start    = 1'b0;

        #50;
        rst_n = 1'b1;
        #20;

        // 1. 덧셈 (A + B): SEL[5:0] = 6'b000_010, Cin = 0 -> 4 + 3 = 7, SW10=1로 mid_result 저장
        apply_and_trigger(4'd4, 4'd3, 1'b0, 6'b000010, 1'b0, 1'b1);

        // 2. prev_on_off=1로 mid_result(7) 사용 후 +1: SEL[5:0] = 6'b000_000, Cin = 1 -> 8
        apply_and_trigger(4'd1, 4'd2, 1'b1, 6'b000000, 1'b1, 1'b0);

        // 3. B == 0 나눗셈 예외 테스트: SEL[2:0] = 3'b110 (나머지), B = 0 -> Z = 4'hF
        apply_and_trigger(4'd9, 4'd0, 1'b0, 6'b000110, 1'b0, 1'b0);

        // 4. 논리 XOR (SEL[3]=1, SEL[1:0]=2'b10): 4'hA ^ 4'h3 = 4'h9
        apply_and_trigger(4'hA, 4'h3, 1'b0, 6'b001010, 1'b0, 1'b0);

        // 5. 좌측 시프트 (SEL[5:4]=2'b01, 전달 A=4'h3): Z = 4'h6
        apply_and_trigger(4'h3, 4'h0, 1'b0, 6'b010000, 1'b0, 1'b0);

        #200;
        $finish;
    end

endmodule