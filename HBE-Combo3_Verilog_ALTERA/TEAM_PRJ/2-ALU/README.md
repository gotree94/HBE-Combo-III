# ALU


```verilog
`timescale 1ns / 1ps

module alu2 #(
    parameter integer CLK_FREQ = 50_000_000,
    parameter integer BAUD_RATE = 115200
)(
    input  wire       clk,
    input  wire       rst_n,

    input  wire [3:0] A,
    input  wire [3:0] B,
    input  wire       CARRYIN,
    input  wire [5:0] SEL,          // SEL[5:4]=Shift, SEL[3]=LU/AU, SEL[2:0]=Op
    input  wire       prev_on_off,  // 순서도의 SEL[6] (1: mid_result 사용, 0: A 사용)
    input  wire       SW10,         // 1일 때 결과 Z를 mid_result에 저장
    input  wire       PARITY_EN,
    input  wire       PARITY_MODE,  // 0: Even, 1: Odd
    input  wire       tx_start,     // UART 전송 트리거 (버튼/펄스 입력)

    output wire [3:0] Z,
    //output wire [3:0] LED,
    output wire [1:0] SEG_COM,
    output wire [7:0] SEG_DATA,
    output wire       UART_TX,
    output wire       uart_busy
);

    // ---------------------------------------------------------
    // 1. 피드백 레지스터(mid_result) 및 입력 선택
    // ---------------------------------------------------------
    reg  [3:0] mid_result;
    wire [3:0] op_a;
    wire [3:0] op_b;
    wire       cin;

    assign op_a = prev_on_off ? mid_result : A;
    assign op_b = B;
    assign cin  = CARRYIN;

    // ---------------------------------------------------------
    // 2. 산술(AU) / 논리(LU) 연산 및 B==0 예외 처리
    // ---------------------------------------------------------
    reg  [3:0] au_res;
    reg  [3:0] lu_res;

    always @(*) begin
        au_res = 4'b0000;
        lu_res = 4'b0000;

        // 논리 연산 (SEL[3] == 1, S5:S4 == 2'b00 기준)
        case (SEL[1:0])
            2'b00:   lu_res = op_a & op_b;
            2'b01:   lu_res = op_a | op_b;
            2'b10:   lu_res = op_a ^ op_b;
            2'b11:   lu_res = ~op_a;
            default: lu_res = 4'b0000;
        endcase

        // 산술 연산 (SEL[3] == 0)
        if (SEL[2] == 1'b0) begin
            case ({SEL[1:0], cin})
                3'b000:  au_res = op_a;
                3'b001:  au_res = op_a + 4'd1;
                3'b010:  au_res = op_a + op_b;
                3'b011:  au_res = op_a + op_b + 4'd1;
                3'b100:  au_res = op_a + (~op_b);
                3'b101:  au_res = op_a + (~op_b) + 4'd1;
                3'b110:  au_res = op_a - 4'd1;
                3'b111:  au_res = op_a;
                default: au_res = 4'b0000;
            endcase
        end else begin
            // SEL[2] == 1: 몫(10) / 나머지(11) 및 0으로 나누기 예외
            if (op_b == 4'd0 && (SEL[1:0] == 2'b10 || SEL[1:0] == 2'b11)) begin
                au_res = 4'b1111;
            end else if (SEL[1:0] == 2'b10) begin
                au_res = op_a / op_b;
            end else if (SEL[1:0] == 2'b11) begin
                au_res = op_a % op_b;
            end else begin
                au_res = op_a;
            end
        end
    end

    // SEL[3]에 따른 LU / AU 선택 후 SEL[5:4] Shift 적용
    wire [3:0] alu_selected;
    reg  [3:0] z_next;

    assign alu_selected = SEL[3] ? lu_res : au_res;

    always @(*) begin
        case (SEL[5:4])
            2'b00:   z_next = alu_selected;
            2'b01:   z_next = {alu_selected[2:0], 1'b0}; // 좌측 이동 (shl)
            2'b10:   z_next = {1'b0, alu_selected[3:1]}; // 우측 이동 (shr)
            2'b11:   z_next = 4'b0000;                  // 클리어
            default: z_next = alu_selected;
        endcase
    end

    reg [3:0] z_reg;
    assign Z   = z_reg;
    //assign LED = z_reg;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            z_reg      <= 4'b0000;
            mid_result <= 4'b0000;
        end else begin
            z_reg <= z_next;
            if (SW10) begin
                mid_result <= z_next;
            end
        end
    end

    // ---------------------------------------------------------
    // 3. B2D (4-bit Binary -> BCD Tens / Ones) 및 7-Segment 구동
    // ---------------------------------------------------------
    wire [3:0] bcd_tens = (z_reg >= 4'd10) ? 4'd1 : 4'd0;
    wire [3:0] bcd_ones = (z_reg >= 4'd10) ? (z_reg - 4'd10) : z_reg;

    reg [15:0] scan_cnt;
    reg        digit_sel;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            scan_cnt  <= 16'd0;
            digit_sel <= 1'b0;
        end else begin
            if (scan_cnt == 16'd49999) begin
                scan_cnt  <= 16'd0;
                digit_sel <= ~digit_sel;
            end else begin
                scan_cnt <= scan_cnt + 16'd1;
            end
        end
    end

    wire [3:0] active_bcd = digit_sel ? bcd_tens : bcd_ones;
    assign SEG_COM = digit_sel ? 2'b10 : 2'b01;

    // SEG_DATA[7:0] -> [A, B, C, D, E, F, G, H] (Common Cathode 기준 예시)
    reg [7:0] seg_pattern;
    always @(*) begin
        case (active_bcd)
            4'd0:    seg_pattern = 8'b1111_1100;
            4'd1:    seg_pattern = 8'b0110_0000;
            4'd2:    seg_pattern = 8'b1101_1010;
            4'd3:    seg_pattern = 8'b1111_0010;
            4'd4:    seg_pattern = 8'b0110_0110;
            4'd5:    seg_pattern = 8'b1011_0110;
            4'd6:    seg_pattern = 8'b1011_1110;
            4'd7:    seg_pattern = 8'b1110_0000;
            4'd8:    seg_pattern = 8'b1111_1110;
            4'd9:    seg_pattern = 8'b1111_0110;
            default: seg_pattern = 8'b0000_0000;
        endcase
    end
    assign SEG_DATA = seg_pattern;

    // ---------------------------------------------------------
    // 4. UART TX (ASCII HEX/DEC 1바이트 송신 + 패리티 옵션)
    // ---------------------------------------------------------
    localparam integer CLKS_PER_BIT = CLK_FREQ / BAUD_RATE;
    localparam [2:0] S_IDLE  = 3'd0,
                     S_START = 3'd1,
                     S_DATA  = 3'd2,
                     S_PAR   = 3'd3,
                     S_STOP  = 3'd4;

    reg [2:0]  tx_state;
    reg [15:0] baud_cnt;
    reg [2:0]  bit_idx;
    reg [7:0]  tx_shift;
    reg        tx_parity_bit;
    reg        tx_pin_reg;

    // 0~9는 '0'~'9', 10~15는 'A'~'F'로 변환하여 PC 시리얼 모니터에서 읽기 쉽게 송신
    wire [7:0] ascii_z = (z_reg < 4'd10) ? (8'h30 + {4'b0000, z_reg})
                                         : (8'h41 + {4'b0000, (z_reg - 4'd10)});
    wire       calc_parity = PARITY_MODE ? ~(^ascii_z) : (^ascii_z);

    assign UART_TX   = tx_pin_reg;
    assign uart_busy = (tx_state != S_IDLE);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            tx_state      <= S_IDLE;
            baud_cnt      <= 16'd0;
            bit_idx       <= 3'd0;
            tx_shift      <= 8'd0;
            tx_parity_bit <= 1'b0;
            tx_pin_reg    <= 1'b1;
        end else begin
            case (tx_state)
                S_IDLE: begin
                    tx_pin_reg <= 1'b1;
                    baud_cnt   <= 16'd0;
                    bit_idx    <= 3'd0;
                    if (tx_start) begin
                        tx_shift      <= ascii_z;
                        tx_parity_bit <= calc_parity;
                        tx_state      <= S_START;
                    end
                end

                S_START: begin
                    tx_pin_reg <= 1'b0;
                    if (baud_cnt == CLKS_PER_BIT - 1) begin
                        baud_cnt <= 16'd0;
                        tx_state <= S_DATA;
                    end else begin
                        baud_cnt <= baud_cnt + 16'd1;
                    end
                end

                S_DATA: begin
                    tx_pin_reg <= tx_shift[bit_idx];
                    if (baud_cnt == CLKS_PER_BIT - 1) begin
                        baud_cnt <= 16'd0;
                        if (bit_idx == 3'd7) begin
                            bit_idx  <= 3'd0;
                            tx_state <= PARITY_EN ? S_PAR : S_STOP;
                        end else begin
                            bit_idx <= bit_idx + 3'd1;
                        end
                    end else begin
                        baud_cnt <= baud_cnt + 16'd1;
                    end
                end

                S_PAR: begin
                    tx_pin_reg <= tx_parity_bit;
                    if (baud_cnt == CLKS_PER_BIT - 1) begin
                        baud_cnt <= 16'd0;
                        tx_state <= S_STOP;
                    end else begin
                        baud_cnt <= baud_cnt + 16'd1;
                    end
                end

                S_STOP: begin
                    tx_pin_reg <= 1'b1;
                    if (baud_cnt == CLKS_PER_BIT - 1) begin
                        baud_cnt <= 16'd0;
                        tx_state <= S_IDLE;
                    end else begin
                        baud_cnt <= baud_cnt + 16'd1;
                    end
                end

                default: tx_state <= S_IDLE;
            endcase
        end
    end

endmodule
```

```
set_location_assignment PIN_T6 -to SEL[5]
set_location_assignment PIN_V1 -to SEL[4]
set_location_assignment PIN_U7 -to SEL[3]
set_location_assignment PIN_U6 -to SEL[2]
set_location_assignment PIN_U5 -to SEL[1]
set_location_assignment PIN_U4 -to SEL[0]

set_location_assignment PIN_V5 -to PARITY_EN
set_location_assignment PIN_V6 -to PARITY_MODE

set_location_assignment PIN_V4 -to A[3]
set_location_assignment PIN_V3 -to A[2]
set_location_assignment PIN_V2 -to A[1]
set_location_assignment PIN_W4 -to A[0]

set_location_assignment PIN_W3 -to B[3]
set_location_assignment PIN_W2 -to B[2]
set_location_assignment PIN_W1 -to B[1]
set_location_assignment PIN_V7 -to B[0]

set_location_assignment PIN_Y3 -to SW10
set_location_assignment PIN_Y4 -to CARRYIN
set_location_assignment PIN_Y2 -to prev_on_off

set_location_assignment PIN_AE11 -to Z[3]
set_location_assignment PIN_AE10 -to Z[2]
set_location_assignment PIN_AF9 -to Z[1]
set_location_assignment PIN_AF8 -to Z[0]

#set_location_assignment PIN_AE11 -to LED[3]
#set_location_assignment PIN_AE10 -to LED[2]
#set_location_assignment PIN_AF9 -to LED[1]
#set_location_assignment PIN_AF8 -to LED[0]

set_location_assignment PIN_U1 -to SEG_COM[1]
set_location_assignment PIN_T7 -to SEG_COM[0]

set_location_assignment PIN_M5 -to SEG_DATA[7]
set_location_assignment PIN_M4 -to SEG_DATA[6]
set_location_assignment PIN_R5 -to SEG_DATA[5]
set_location_assignment PIN_R4 -to SEG_DATA[4]
set_location_assignment PIN_R3 -to SEG_DATA[3]
# set_location_assignment PIN_XX -to SEG_DATA[2]
set_location_assignment PIN_P7 -to SEG_DATA[1]
set_location_assignment PIN_T4 -to SEG_DATA[0]
```
