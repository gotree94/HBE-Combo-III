# DOT MAtrix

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

## VHDL 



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
