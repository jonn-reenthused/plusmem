; input.asm
;
; CPC Plus / GX4000 input backend contract skeleton.
;
; This file is the intended assembly-side implementation target for the raw
; input API used by runtime/glue/c_api_wrappers.c when
; CEEPCEE_RUNTIME_USE_HW_INPUT_RAW_API is enabled.
;
; Expected exported symbols:
;   ceepcee_hw_input_poll
;   ceepcee_hw_input_raw
;
; The raw mask layout is defined in runtime/include/cpc_runtime.h:
;   bit0 = UP
;   bit1 = DOWN
;   bit2 = LEFT
;   bit3 = RIGHT
;   bit4 = BUTTON1
;   bit5 = BUTTON2
;   bit6 = START
;
; For the current mixed-backend test flow, runtime/hw/input_backend_stub.c
; provides the same symbol surface in C. When this assembly file is filled in,
; the stub can be removed without changing gameplay or test code.

; sjasmplus-friendly labels are shown below as the intended shape. The file is
; not yet wired into the build system.

ceepcee_hw_input_poll:
	ret

; uint8_t ceepcee_hw_input_raw(uint8_t player)
; On entry: A = player index (0 or 1)
; On return: A = normalized raw mask.
; Placeholder implementation returns 0 until hardware mapping is added.
ceepcee_hw_input_raw:
	xor a
	ret
