# ============================================================================
# DOOR_LOCK_radix.do  -  ModelSim 사용자 정의 radix (상태/메시지/음 이름으로 표시)
#   사용:  vsim 로드 후  ->  do DOOR_LOCK_radix.do
# ============================================================================

# DOOR_FSM.STATE
radix define FSM_STATE {
    2'b00 "IDLE",
    2'b01 "ALARM",
    2'b10 "OPEN",
    -default unsigned
}

# DOOR_FSM.MSG / VFD_CTRL.MSG_SEL / VFD_CTRL.SHOWN
radix define VFD_MSG {
    2'b00 "ENTER PASSWORD",
    2'b01 "DOOR OPEN!!!!",
    2'b10 "PASSWORD WRONG!!",
    -default unsigned
}

# STEP_MOTOR.ST
radix define MOTOR_ST {
    2'b00 "M_IDLE",
    2'b01 "M_LEFT",
    2'b10 "M_RIGHT",
    -default unsigned
}

# STEP_MOTOR.PHASE (코일 시퀀스)
radix define MOTOR_PHASE {
    2'b00 "1100",
    2'b01 "0110",
    2'b10 "0011",
    2'b11 "1001"
}

# 스텝모터 코일 {A,B,AN,BN}
radix define COIL_PAT {
    4'b0000 "OFF",
    4'b1100 "A+B",
    4'b0110 "B+AN",
    4'b0011 "AN+BN",
    4'b1001 "BN+A",
    -default binary
}

# VFD_CTRL.ST
radix define VFD_ST {
    2'b00 "S_PWR",
    2'b01 "S_WRITE",
    2'b10 "S_IDLE",
    -default unsigned
}

# VFD_CTRL.PH (바이트 쓰기 단계)
radix define VFD_PH {
    2'b00 "SETUP",
    2'b01 "E_HIGH",
    2'b10 "E_LOW(LATCH)",
    2'b11 "WAIT"
}

# VFD_CTRL.STEP (쓰기 순서)
radix define VFD_STEP {
    6'd0 "FUNC_SET",
    6'd1 "DISP_ON",
    6'd2 "ENTRY_MODE",
    6'd3 "CLEAR",
    6'd4 "LINE1_ADDR",
    -default unsigned
}

# VFD 명령/데이터 바이트
radix define VFD_CMD {
    8'h3C "FUNC_SET",
    8'h0C "DISP_ON",
    8'h06 "ENTRY_MODE",
    8'h01 "CLEAR",
    8'h80 "LINE1",
    8'hC0 "LINE2",
    -default ascii
}

# PIEZO_CTRL.HALF (50MHz 반주기 카운트 -> 음 이름)
radix define PIEZO_NOTE {
    16'd47755 "DO(523Hz)",
    16'd37921 "MI(659Hz)",
    16'd31888 "SOL(784Hz)",
    16'd25000 "BEEP(1kHz)",
    16'd0     "OFF",
    -default unsigned
}

# PIEZO_CTRL.NOTE_IDX
radix define NOTE_IDX {
    2'b00 "DO",
    2'b01 "MI",
    2'b10 "SOL",
    -default unsigned
}
