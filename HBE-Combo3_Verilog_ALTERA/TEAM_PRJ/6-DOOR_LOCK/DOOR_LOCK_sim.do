# ============================================================================
# DOOR_LOCK_sim.do  -  컴파일 / 시뮬레이션 / 파형 구성 (ModelSim)
#   사용:  ModelSim 콘솔에서  do DOOR_LOCK_sim.do
#   필요 파일(같은 폴더): DOOR_LOCK.V, DOOR_LOCK_TB.V, DOOR_LOCK_radix.do
#   빠른 시뮬레이션(+define+FAST).  실제 타이밍으로 돌리려면 아래 vlog 줄에서 +define+FAST 삭제
# ============================================================================
catch {quit -sim}
if {[file exists work]} { vdel -lib work -all }
vlib work
vmap work work

vlog +define+FAST DOOR_LOCK.V DOOR_LOCK_TB.V
vsim -voptargs=+acc work.DOOR_LOCK_TB

do DOOR_LOCK_radix.do

configure wave -signalnamewidth 1
configure wave -namecolwidth 230
configure wave -valuecolwidth 120

# ---- 입력 -----------------------------------------------------------------
add wave -divider {INPUT}
add wave -label {CLK2} /DOOR_LOCK_TB/CLK2
add wave -label {RESETN} /DOOR_LOCK_TB/RESETN
add wave -label {SW(10:1)} -radix binary /DOOR_LOCK_TB/SW
add wave -label {BUS_SW(8:1)} -radix binary /DOOR_LOCK_TB/BUS_SW
add wave -label {TICK_1MS} /DOOR_LOCK_TB/dut/TICK_1MS
add wave -label {PRESS(SW10..SW1)} -radix binary /DOOR_LOCK_TB/dut/PRESS

# ---- 키 입력 / 비교 -----------------------------------------------------------
add wave -divider {ENTRY}
add wave -label {ENTERED} -radix binary   /DOOR_LOCK_TB/dut/ENTERED
add wave -label {COUNT} -radix unsigned /DOOR_LOCK_TB/dut/COUNT
add wave -label {FULL} /DOOR_LOCK_TB/dut/FULL
add wave -label {BS2(BUS_SW sync)} -radix binary /DOOR_LOCK_TB/dut/BS2
add wave -label {MATCH} /DOOR_LOCK_TB/dut/MATCH

# ---- FSM ------------------------------------------------------------------
add wave -divider {FSM}
add wave -label {STATE} -radix FSM_STATE /DOOR_LOCK_TB/dut/U_FSM/STATE
add wave -label {ALARM} /DOOR_LOCK_TB/dut/ALARM
add wave -label {MOTOR_START} /DOOR_LOCK_TB/dut/MOTOR_START
add wave -label {MELODY_START} /DOOR_LOCK_TB/dut/MELODY_START
add wave -label {MOTOR_DONE} /DOOR_LOCK_TB/dut/MOTOR_DONE
add wave -label {MELODY_DONE} /DOOR_LOCK_TB/dut/MELODY_DONE
add wave -label {ENTRY_CLR} /DOOR_LOCK_TB/dut/ENTRY_CLR_FSM
add wave -label {MSG} -radix VFD_MSG /DOOR_LOCK_TB/dut/MSG

# ---- LED ------------------------------------------------------------------
add wave -divider {LED}
add wave -label {LED(16:1)} -radix binary /DOOR_LOCK_TB/LED

# ---- 스텝모터 -------------------------------------------------------------
add wave -divider {STEP MOTOR}
add wave -label {ST} -radix MOTOR_ST    /DOOR_LOCK_TB/dut/U_MOTOR/ST
add wave -label {PHASE} -radix MOTOR_PHASE /DOOR_LOCK_TB/dut/U_MOTOR/PHASE
add wave -label {STEP_CNT} -radix unsigned /DOOR_LOCK_TB/dut/U_MOTOR/STEP_CNT
add wave -label {COIL(A,B,AN,BN)} -radix COIL_PAT /DOOR_LOCK_TB/COIL
add wave -label {STEP_A} /DOOR_LOCK_TB/STEP_A
add wave -label {STEP_B} /DOOR_LOCK_TB/STEP_B
add wave -label {STEP_AN} /DOOR_LOCK_TB/STEP_AN
add wave -label {STEP_BN} /DOOR_LOCK_TB/STEP_BN

# ---- 피에조 ---------------------------------------------------------------
add wave -divider {PIEZO}
add wave -label {PLAYING} /DOOR_LOCK_TB/dut/U_PIEZO/PLAYING
add wave -label {NOTE_IDX} -radix NOTE_IDX   /DOOR_LOCK_TB/dut/U_PIEZO/NOTE_IDX
add wave -label {BEEP_ON} /DOOR_LOCK_TB/dut/U_PIEZO/BEEP_ON
add wave -label {HALF} -radix PIEZO_NOTE /DOOR_LOCK_TB/dut/U_PIEZO/HALF
add wave -label {PIEZO} /DOOR_LOCK_TB/PIEZO

# ---- VFD ------------------------------------------------------------------
add wave -divider {VFD}
add wave -label {VFD_ST} -radix VFD_ST   /DOOR_LOCK_TB/dut/U_VFD/ST
add wave -label {VFD_PH} -radix VFD_PH   /DOOR_LOCK_TB/dut/U_VFD/PH
add wave -label {VFD_STEP} -radix VFD_STEP /DOOR_LOCK_TB/dut/U_VFD/STEP
add wave -label {SHOWN} -radix VFD_MSG  /DOOR_LOCK_TB/dut/U_VFD/SHOWN
add wave -label {VFD_RS} /DOOR_LOCK_TB/VFD_RS
add wave -label {VFD_RW} /DOOR_LOCK_TB/VFD_RW
add wave -label {VFD_E} /DOOR_LOCK_TB/VFD_E
add wave -label {VFD_D(7:0)} -radix VFD_CMD /DOOR_LOCK_TB/VFD_D
add wave -label {VFD_LINE(화면 문자)} -radix ascii /DOOR_LOCK_TB/VFD_LINE

# ---- 실행 -----------------------------------------------------------------
run -all
wave zoom full
