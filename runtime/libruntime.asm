; libruntime.asm
; Z80 Runtime Library for CeePCee
; Provides arithmetic and utility helper functions

; srand(unsigned int seed)
; Input: (__srand_arg_0) = seed
srand:
	ld hl, (__srand_arg_0)
	ld (rand_state), hl
	ret

; rand(void)
; Output: HL = pseudo-random value in range 0..32767
rand:
	ld hl, (rand_state)
	ld d, h
	ld e, l
	add hl, hl
	add hl, hl
	add hl, de
	inc hl
	ld (rand_state), hl
	res 7, h
	ret

; strlen(const char* text)
; Input: (__strlen_arg_0) = pointer to zero-terminated string
; Output: HL = length
strlen:
	ld hl, (__strlen_arg_0)
	ld bc, 0

.strlen_loop:
	ld a, (hl)
	or a
	jr z, .strlen_done
	inc hl
	inc bc
	jr .strlen_loop

.strlen_done:
	ld h, b
	ld l, c
	ret

rand_state:
	dw 1

sp1_slot_size: equ 10
sp1_slot_active_offset: equ 4
sp1_slot_sprite_id_offset: equ 5
sp1_slot_x_offset: equ 6
sp1_slot_y_offset: equ 8

; Minimal z88dk compatibility stubs used during bring-up.
; These keep imported samples assembling while proper runtime/bridge
; implementations are added.

wait:
	ld b, 4
.wait_loop:
	call cpc_vblank_wait
	ld hl, tick
	inc (hl)
	djnz .wait_loop
	ld a, (tick)
	ld (timer), a
	xor a
	ld l, a
	ld h, a
	ret

setup_int:
	xor a
	ld (tick), a
	ld (timer), a
	ret

in_wait_key:
	call __z88dk_poll_pad_raw
	or a
	ret nz
	call cpc_vblank_wait
	jr in_wait_key

in_wait_nokey:
	call __z88dk_poll_pad_raw
	or a
	ret z
	call cpc_vblank_wait
	jr in_wait_nokey

in_inkey:
	call __z88dk_poll_pad_raw
	ld l, 0
	ld h, 0
	bit 2, a
	jr z, .inkey_not_left
	ld l, 'L'
	ret
.inkey_not_left:
	bit 3, a
	jr z, .inkey_not_right
	ld l, 'R'
	ret
.inkey_not_right:
	bit 0, a
	jr z, .inkey_not_up
	ld l, 'T'
	ret
.inkey_not_up:
	bit 6, a
	jr z, .inkey_not_start
	ld l, '1'
	ret
.inkey_not_start:
	bit 4, a
	jr z, .inkey_not_button1
	ld l, '2'
	ret
.inkey_not_button1:
	bit 5, a
	jr z, .inkey_not_button2
	ld l, '3'
	ret
.inkey_not_button2:
	bit 1, a
	jr z, .inkey_done
	ld l, '4'
.inkey_done:
	ret

in_key_scancode:
	ld hl, (__in_key_scancode_arg_0)
	ld a, l
	ld hl, 0
	cp 'L'
	jr z, .scancode_left
	cp 'R'
	jr z, .scancode_right
	cp 'T'
	jr z, .scancode_thrust
	cp '1'
	jr z, .scancode_start
	cp '2'
	jr z, .scancode_button1
	cp '3'
	jr z, .scancode_button2
	cp '4'
	jr z, .scancode_down
	ret
.scancode_left:
	ld l, 0x04
	ret
.scancode_right:
	ld l, 0x08
	ret
.scancode_thrust:
	ld l, 0x01
	ret
.scancode_start:
	ld l, 0x40
	ret
.scancode_button1:
	ld l, 0x10
	ret
.scancode_button2:
	ld l, 0x20
	ret
.scancode_down:
	ld l, 0x02
	ret

in_stick_keyboard:
	call __z88dk_poll_pad_raw
	ld b, a
	ld hl, (__in_stick_keyboard_arg_0)
	ld c, 0
	ld a, (hl)
	and b
	jr z, .kbd_no_left
	ld a, c
	or 0x04
	ld c, a
.kbd_no_left:
	inc hl
	inc hl
	ld a, (hl)
	and b
	jr z, .kbd_no_right
	ld a, c
	or 0x08
	ld c, a
.kbd_no_right:
	inc hl
	inc hl
	ld a, (hl)
	and b
	jr z, .kbd_no_up
	ld a, c
	or 0x01
	ld c, a
.kbd_no_up:
	inc hl
	inc hl
	ld a, (hl)
	and b
	jr z, .kbd_no_down
	ld a, c
	or 0x02
	ld c, a
.kbd_no_down:
	inc hl
	inc hl
	ld a, (hl)
	and b
	jr z, .kbd_done
	ld a, c
	or 0x10
	ld c, a
.kbd_done:
	ld l, c
	ld h, 0
	ret

in_stick_kempston:
	call __z88dk_poll_pad_raw
	call __z88dk_raw_to_stick
	ret

in_stick_sinclair1:
	call __z88dk_poll_pad_raw
	call __z88dk_raw_to_stick
	ret

playfx:
	ret

dzx7_standard:
	ld hl, (__dzx7_standard_arg_0)
	ld de, (__dzx7_standard_arg_1)
	ld a, 0x80

.copy_byte_loop:
	ldi

.main_loop:
	call .next_bit
	jr nc, .copy_byte_loop

	push de
	ld bc, 0
	ld d, b

.len_size_loop:
	inc d
	call .next_bit
	jr nc, .len_size_loop

.len_value_loop:
	call nc, .next_bit
	rl c
	rl b
	jr c, .done
	dec d
	jr nz, .len_value_loop
	inc bc

	ld e, (hl)
	inc hl
	sla e
	inc e
	jr nc, .offset_end
	ld d, 0x10

.rld_next_bit:
	call .next_bit
	rl d
	jr nc, .rld_next_bit
	inc d
	srl d

.offset_end:
	rr e
	ex (sp), hl
	push hl
	sbc hl, de
	pop de
	ldir
	pop hl
	jr nc, .main_loop
	ret

.done:
	pop hl
	ret

.next_bit:
	add a, a
	ret nz
	ld a, (hl)
	inc hl
	rla
	ret

balloc_addmem:
	ret

im2_init:
	ret

z80_bpoke:
	ld hl, (__z80_bpoke_arg_0)
	ld a, (__z80_bpoke_arg_1)
	ld (hl), a
	ret

z80_bpeek:
	ld hl, (__z80_bpeek_arg_0)
	ld a, (hl)
	ld l, a
	ld h, 0
	ret

z80_wpoke:
	ld hl, (__z80_wpoke_arg_0)
	ld de, (__z80_wpoke_arg_1)
	ld (hl), e
	inc hl
	ld (hl), d
	ret

z80_wpeek:
	ld hl, (__z80_wpeek_arg_0)
	ld e, (hl)
	inc hl
	ld d, (hl)
	ex de, hl
	ret

__z80_bpoke_arg_0: dw 0
__z80_bpoke_arg_1: dw 0
__z80_bpeek_arg_0: dw 0
__z80_wpoke_arg_0: dw 0
__z80_wpoke_arg_1: dw 0
__z80_wpeek_arg_0: dw 0

balloc_reset:
	ret

z80_delay_ms:
	ret

zx_pxy2aaddr:
	ld hl, 0
	ret

zx_border:
	ld hl, (__zx_border_arg_0)
	ld (__cpc_border_set_arg_0), hl
	call cpc_border_set
	ret

sp1_SetPrintPos:
	ld hl, (__sp1_SetPrintPos_arg_0)
	ld de, 4
	add hl, de
	ld de, (__sp1_SetPrintPos_arg_1)
	ld a, e
	ld (sp1_print_row), a
	ld (hl), a
	inc hl
	ld de, (__sp1_SetPrintPos_arg_2)
	ld a, e
	ld (sp1_print_col), a
	ld (hl), a
	ret

sp1_PrintString:
	ld a, (sp1_print_row)
	ld l, a
	ld h, 0
	ld (__cpc_text_print_at_arg_1), hl
	ld a, (sp1_print_col)
	ld l, a
	ld h, 0
	ld (__cpc_text_print_at_arg_0), hl
	ld hl, (__sp1_PrintString_arg_1)
	ld (__cpc_text_print_at_arg_2), hl
	call cpc_text_print_at
	ret

sp1_PrintAtInv:
	ld hl, (__sp1_PrintAtInv_arg_0)
	ld (__cpc_text_print_at_arg_1), hl
	ld hl, (__sp1_PrintAtInv_arg_1)
	ld (__cpc_text_print_at_arg_0), hl
	ld hl, (__sp1_PrintAtInv_arg_3)
	ld a, l
	ld (sp1_char_buffer), a
	xor a
	ld (sp1_char_buffer + 1), a
	ld hl, sp1_char_buffer
	ld (__cpc_text_print_at_arg_2), hl
	call cpc_text_print_at
	ret

sp1_ClearRectInv:
	ld hl, (__sp1_ClearRectInv_arg_0)
	ld a, (hl)
	ld (sp1_rect_row), a
	inc hl
	ld a, (hl)
	ld (sp1_rect_col), a
	inc hl
	ld a, (hl)
	ld (sp1_rect_width), a
	inc hl
	ld a, (hl)
	ld (sp1_rect_height), a

	ld a, (sp1_rect_width)
	cp 32
	jr c, .clear_width_ok
	ld a, 32
	ld (sp1_rect_width), a
.clear_width_ok:
	ld hl, sp1_clear_buffer
	ld b, a
	ld a, ' '
.clear_fill_loop:
	ld (hl), a
	inc hl
	djnz .clear_fill_loop
	xor a
	ld (hl), a

	ld a, (sp1_rect_height)
	ld b, a
	ld a, b
	or a
	ret z
.clear_row_loop:
	ld a, (sp1_rect_col)
	ld l, a
	ld h, 0
	ld (__cpc_text_print_at_arg_0), hl
	ld a, (sp1_rect_row)
	ld l, a
	ld h, 0
	ld (__cpc_text_print_at_arg_1), hl
	ld hl, sp1_clear_buffer
	ld (__cpc_text_print_at_arg_2), hl
	call cpc_text_print_at
	ld a, (sp1_rect_row)
	inc a
	ld (sp1_rect_row), a
	djnz .clear_row_loop
	ret

sp1_UpdateNow:
	ret

sp1_CreateSpr:
	ld hl, sp1_sprite_pool
	ld b, 16
	ld c, 0
.create_find_slot:
	ld de, sp1_slot_active_offset
	add hl, de
	ld a, (hl)
	or a
	jr z, .create_use_slot
	ld de, sp1_slot_active_offset
	or a
	sbc hl, de
	ld de, sp1_slot_size
	add hl, de
	inc c
	djnz .create_find_slot
	ld hl, 0
	ret
.create_use_slot:
	ld de, sp1_slot_active_offset
	or a
	sbc hl, de
	ld de, (__sp1_CreateSpr_arg_3)
	ld (hl), e
	inc hl
	ld (hl), d
	inc hl
	xor a
	ld (hl), a
	inc hl
	ld (hl), a
	ld de, sp1_slot_active_offset - 3
	add hl, de
	ld (hl), 1
	inc hl
	ld a, c
	ld (hl), a
	inc hl
	xor a
	ld (hl), a
	inc hl
	ld (hl), a
	inc hl
	ld (hl), a
	inc hl
	ld (hl), a
	ld a, c
	ld l, a
	ld h, 0
	ld (__cpc_sprite_show_arg_0), hl
	ld hl, 1
	ld (__cpc_sprite_show_arg_1), hl
	call cpc_sprite_show
	ld hl, sp1_sprite_pool
	ld a, c
	and a
	jr z, .create_done
.create_offset_loop:
	ld de, sp1_slot_size
	add hl, de
	dec a
	jr nz, .create_offset_loop
.create_done:
	ret

sp1_AddColSpr:
	ld hl, (__sp1_AddColSpr_arg_0)
	call __sp1_handle_to_slot
	ret z
	ld de, (__sp1_AddColSpr_arg_3)
	inc hl
	inc hl
	ld (hl), e
	inc hl
	ld (hl), d
	ret

sp1_IterateSprChar:
	ret

sp1_MoveSprAbs:
	ld hl, (__sp1_MoveSprAbs_arg_0)
	call __sp1_handle_to_slot
	ret z
	ld hl, (__sp1_MoveSprAbs_arg_3)
	add hl, hl
	add hl, hl
	add hl, hl
	ld (__sp1_temp_x), hl
	ld hl, (__sp1_MoveSprAbs_arg_4)
	add hl, hl
	add hl, hl
	add hl, hl
	ld (__sp1_temp_y), hl
	call __sp1_move_slot_from_temp
	ret

sp1_MoveSprPix:
	ld hl, (__sp1_MoveSprPix_arg_0)
	call __sp1_handle_to_slot
	ret z
	ld hl, (__sp1_MoveSprPix_arg_3)
	ld (__sp1_temp_x), hl
	ld hl, (__sp1_MoveSprPix_arg_4)
	ld (__sp1_temp_y), hl
	call __sp1_move_slot_from_temp
	ret

sp1_DeleteSpr:
	ld hl, (__sp1_DeleteSpr_arg_0)
	call __sp1_handle_to_slot
	ret z
	ld de, sp1_slot_active_offset
	add hl, de
	xor a
	ld (hl), a
	inc hl
	ld a, (hl)
	ld l, a
	ld h, 0
	ld (__cpc_sprite_show_arg_0), hl
	ld hl, 0
	ld (__cpc_sprite_show_arg_1), hl
	call cpc_sprite_show
	ret

sp1_Initialize:
	call cpc_text_clear
	ret

sp1_Invalidate:
	ret

sp1_TileEntry:
	ret

tick:
	db 0

timer:
	db 0

sp1_char_buffer:
	db 0, 0

sp1_clear_buffer:
	ds 33, 0

sp1_rect_row:
	db 0

sp1_rect_col:
	db 0

sp1_print_row:
	db 0

sp1_print_col:
	db 0

sp1_rect_width:
	db 0

sp1_rect_height:
	db 0

__sp1_temp_x:
	dw 0

__sp1_temp_y:
	dw 0

__srand_arg_0: dw 0
__srand_arg_1: dw 0
__srand_arg_2: dw 0
__srand_arg_3: dw 0
__srand_arg_4: dw 0
__srand_arg_5: dw 0
__srand_arg_6: dw 0
__srand_arg_7: dw 0

__strlen_arg_0: dw 0
__strlen_arg_1: dw 0
__strlen_arg_2: dw 0
__strlen_arg_3: dw 0
__strlen_arg_4: dw 0
__strlen_arg_5: dw 0
__strlen_arg_6: dw 0
__strlen_arg_7: dw 0

__in_key_scancode_arg_0: dw 0
__in_key_scancode_arg_1: dw 0
__in_key_scancode_arg_2: dw 0
__in_key_scancode_arg_3: dw 0
__in_key_scancode_arg_4: dw 0
__in_key_scancode_arg_5: dw 0
__in_key_scancode_arg_6: dw 0
__in_key_scancode_arg_7: dw 0

__in_stick_keyboard_arg_0: dw 0
__in_stick_keyboard_arg_1: dw 0
__in_stick_keyboard_arg_2: dw 0
__in_stick_keyboard_arg_3: dw 0
__in_stick_keyboard_arg_4: dw 0
__in_stick_keyboard_arg_5: dw 0
__in_stick_keyboard_arg_6: dw 0
__in_stick_keyboard_arg_7: dw 0

__dzx7_standard_arg_0: dw 0
__dzx7_standard_arg_1: dw 0
__dzx7_standard_arg_2: dw 0
__dzx7_standard_arg_3: dw 0
__dzx7_standard_arg_4: dw 0
__dzx7_standard_arg_5: dw 0
__dzx7_standard_arg_6: dw 0
__dzx7_standard_arg_7: dw 0

__zx_border_arg_0: dw 0
__zx_border_arg_1: dw 0
__zx_border_arg_2: dw 0
__zx_border_arg_3: dw 0
__zx_border_arg_4: dw 0
__zx_border_arg_5: dw 0
__zx_border_arg_6: dw 0
__zx_border_arg_7: dw 0

__sp1_SetPrintPos_arg_0: dw 0
__sp1_SetPrintPos_arg_1: dw 0
__sp1_SetPrintPos_arg_2: dw 0
__sp1_SetPrintPos_arg_3: dw 0
__sp1_SetPrintPos_arg_4: dw 0
__sp1_SetPrintPos_arg_5: dw 0
__sp1_SetPrintPos_arg_6: dw 0
__sp1_SetPrintPos_arg_7: dw 0

__sp1_PrintString_arg_0: dw 0
__sp1_PrintString_arg_1: dw 0
__sp1_PrintString_arg_2: dw 0
__sp1_PrintString_arg_3: dw 0
__sp1_PrintString_arg_4: dw 0
__sp1_PrintString_arg_5: dw 0
__sp1_PrintString_arg_6: dw 0
__sp1_PrintString_arg_7: dw 0

__sp1_PrintAtInv_arg_0: dw 0
__sp1_PrintAtInv_arg_1: dw 0
__sp1_PrintAtInv_arg_2: dw 0
__sp1_PrintAtInv_arg_3: dw 0
__sp1_PrintAtInv_arg_4: dw 0
__sp1_PrintAtInv_arg_5: dw 0
__sp1_PrintAtInv_arg_6: dw 0
__sp1_PrintAtInv_arg_7: dw 0

__sp1_ClearRectInv_arg_0: dw 0
__sp1_ClearRectInv_arg_1: dw 0
__sp1_ClearRectInv_arg_2: dw 0
__sp1_ClearRectInv_arg_3: dw 0
__sp1_ClearRectInv_arg_4: dw 0
__sp1_ClearRectInv_arg_5: dw 0
__sp1_ClearRectInv_arg_6: dw 0
__sp1_ClearRectInv_arg_7: dw 0

__sp1_CreateSpr_arg_0: dw 0
__sp1_CreateSpr_arg_1: dw 0
__sp1_CreateSpr_arg_2: dw 0
__sp1_CreateSpr_arg_3: dw 0
__sp1_CreateSpr_arg_4: dw 0
__sp1_CreateSpr_arg_5: dw 0
__sp1_CreateSpr_arg_6: dw 0
__sp1_CreateSpr_arg_7: dw 0

__sp1_AddColSpr_arg_0: dw 0
__sp1_AddColSpr_arg_1: dw 0
__sp1_AddColSpr_arg_2: dw 0
__sp1_AddColSpr_arg_3: dw 0
__sp1_AddColSpr_arg_4: dw 0
__sp1_AddColSpr_arg_5: dw 0
__sp1_AddColSpr_arg_6: dw 0
__sp1_AddColSpr_arg_7: dw 0

__sp1_IterateSprChar_arg_0: dw 0
__sp1_IterateSprChar_arg_1: dw 0
__sp1_IterateSprChar_arg_2: dw 0
__sp1_IterateSprChar_arg_3: dw 0
__sp1_IterateSprChar_arg_4: dw 0
__sp1_IterateSprChar_arg_5: dw 0
__sp1_IterateSprChar_arg_6: dw 0
__sp1_IterateSprChar_arg_7: dw 0

__sp1_MoveSprAbs_arg_0: dw 0
__sp1_MoveSprAbs_arg_1: dw 0
__sp1_MoveSprAbs_arg_2: dw 0
__sp1_MoveSprAbs_arg_3: dw 0
__sp1_MoveSprAbs_arg_4: dw 0
__sp1_MoveSprAbs_arg_5: dw 0
__sp1_MoveSprAbs_arg_6: dw 0
__sp1_MoveSprAbs_arg_7: dw 0

__sp1_MoveSprPix_arg_0: dw 0
__sp1_MoveSprPix_arg_1: dw 0
__sp1_MoveSprPix_arg_2: dw 0
__sp1_MoveSprPix_arg_3: dw 0
__sp1_MoveSprPix_arg_4: dw 0
__sp1_MoveSprPix_arg_5: dw 0
__sp1_MoveSprPix_arg_6: dw 0
__sp1_MoveSprPix_arg_7: dw 0

__sp1_DeleteSpr_arg_0: dw 0
__sp1_DeleteSpr_arg_1: dw 0
__sp1_DeleteSpr_arg_2: dw 0
__sp1_DeleteSpr_arg_3: dw 0
__sp1_DeleteSpr_arg_4: dw 0
__sp1_DeleteSpr_arg_5: dw 0
__sp1_DeleteSpr_arg_6: dw 0
__sp1_DeleteSpr_arg_7: dw 0

sp1_sprite_pool:
	defs 16 * sp1_slot_size, 0

__sp1_handle_to_slot:
	ld a, h
	or l
	ret z
	ld de, sp1_sprite_pool
	or a
	sbc hl, de
	ret c
	ld de, 16 * sp1_slot_size
	or a
	sbc hl, de
	jr nc, .bad_handle
	add hl, de
	ld de, sp1_sprite_pool
	add hl, de
	ld de, sp1_slot_active_offset
	add hl, de
	ld a, (hl)
	or a
	jr z, .bad_handle
	ld de, sp1_slot_active_offset
	or a
	sbc hl, de
	ret
.bad_handle:
	xor a
	ld h, a
	ld l, a
	ret

__sp1_move_slot_from_temp:
	push hl
	ld de, sp1_slot_sprite_id_offset
	add hl, de
	ld a, (hl)
	ld l, a
	ld h, 0
	ld (__cpc_sprite_move_arg_0), hl
	pop hl
	ld de, sp1_slot_x_offset
	add hl, de
	ld de, (__sp1_temp_x)
	ld (hl), e
	inc hl
	ld (hl), d
	ld (__cpc_sprite_move_arg_1), de
	inc hl
	ld de, (__sp1_temp_y)
	ld (hl), e
	inc hl
	ld (hl), d
	ld (__cpc_sprite_move_arg_2), de
	call cpc_sprite_move
	ret

__z88dk_poll_pad_raw:
	call cpc_input_poll
	ld a, (__gx4000_input_state)
	and 0x7F
	ret

__z88dk_raw_to_stick:
	ld c, 0
	bit 0, a
	jr z, .raw_no_up
	ld a, c
	or 0x01
	ld c, a
	ld a, (__gx4000_input_state)
	and 0x7F
.raw_no_up:
	bit 1, a
	jr z, .raw_no_down
	ld a, c
	or 0x02
	ld c, a
	ld a, (__gx4000_input_state)
	and 0x7F
.raw_no_down:
	bit 2, a
	jr z, .raw_no_left
	ld a, c
	or 0x04
	ld c, a
	ld a, (__gx4000_input_state)
	and 0x7F
.raw_no_left:
	bit 3, a
	jr z, .raw_no_right
	ld a, c
	or 0x08
	ld c, a
	ld a, (__gx4000_input_state)
	and 0x7F
.raw_no_right:
	bit 4, a
	jr z, .raw_no_fire1
	ld a, c
	or 0x10
	ld c, a
	ld a, (__gx4000_input_state)
	and 0x7F
.raw_no_fire1:
	bit 5, a
	jr z, .raw_done
	ld a, c
	or 0x10
	ld c, a
.raw_done:
	ld l, c
	ld h, 0
	ret

; 16-bit unsigned multiplication
; Input:  HL = multiplicand, DE = multiplier
; Output: HL = product
; Uses: BC (accumulator), affects A
; Formula: Uses binary multiplication via shifting and conditional addition
__mul16:
	push bc
	
	xor a           ; A = 0
	ld c, a         ; C = 0
	ld b, a         ; B = 0 (BC = accumulator for result)
	
	ld a, d
	or e            ; Check if DE == 0
	jr z, __mul16_done_zero
	
__mul16_iteration:
	; Check if DE is odd (E & 1)
	ld a, e
	and 1
	jr z, __mul16_skip_add
	
	; Add HL to BC (BC += HL)
	ld a, c
	add a, l
	ld c, a
	ld a, b
	adc a, h
	ld b, a
	
__mul16_skip_add:
	; Shift HL left (HL *= 2)
	add hl, hl
	
	; Shift DE right (DE /= 2) - logical right shift for unsigned multiply
	srl d
	rr e
	
	; Check if DE is zero
	ld a, d
	or e
	jr nz, __mul16_iteration
	
	; Result in BC, move to HL
	ld l, c
	ld h, b
	pop bc
	ret
	
__mul16_done_zero:
	xor a
	ld l, a
	ld h, a
	pop bc
	ret

; 16-bit logical left shift
; Input:  HL = value, DE = shift count
; Output: HL = value << count
; Uses: BC, affects A
__shl16:
	push bc
	ld a, d
	or a
	jr nz, __shl16_zero
	ld a, e
	cp 16
	jr nc, __shl16_zero
	ld b, a
	ld a, b
	or a
	jr z, __shl16_done

__shl16_loop:
	add hl, hl
	djnz __shl16_loop

__shl16_done:
	pop bc
	ret

__shl16_zero:
	ld hl, 0
	pop bc
	ret

; 16-bit logical right shift
; Input:  HL = value, DE = shift count
; Output: HL = value >> count
; Uses: BC, affects A
__shr16:
	push bc
	ld a, d
	or a
	jr nz, __shr16_zero
	ld a, e
	cp 16
	jr nc, __shr16_zero
	ld b, a
	ld a, b
	or a
	jr z, __shr16_done

__shr16_loop:
	srl h
	rr l
	djnz __shr16_loop

__shr16_done:
	pop bc
	ret

__shr16_zero:
	ld hl, 0
	pop bc
	ret

; 16-bit unsigned division
; Input:  HL = dividend, DE = divisor
; Output: HL = quotient, DE = remainder
; Uses: BC (accumulator for quotient)
; Note: Division by zero produces quotient 0, remainder 0
__div16:
	push bc
	
	; Check if divisor is zero
	ld a, d
	or e
	jr z, __div16_done_zero
	
	; Check if divisor is 1
	ld a, d
	or a
	jr nz, __div16_do_long_division
	ld a, e
	cp 1
	jr nz, __div16_do_long_division
	
	; Divisor is 1: quotient = dividend, remainder = 0
	ex de, hl       ; DE = dividend (quotient)
	ld h, 0
	ld l, 0         ; HL = 0 (remainder)
	pop bc
	ret
	
__div16_do_long_division:
	; Quotient accumulator in BC
	ld b, 0
	ld c, 0
	
__div16_loop:
	; Check if HL (remainder) >= DE (divisor)
	; Compare: HL vs DE
	ld a, h
	cp d
	jr c, __div16_done  ; HL < DE, done
	jr nz, __div16_subtract ; HL > DE, subtract
	
	; H == D, compare L and E
	ld a, l
	cp e
	jr c, __div16_done  ; L < E, done
	
__div16_subtract:
	; HL >= DE, so subtract DE from HL
	ld a, l
	sub e
	ld l, a
	ld a, h
	sbc a, d
	ld h, a
	
	; Increment quotient (BC)
	inc bc
	
	; Loop again
	jr __div16_loop
	
__div16_done:
	; HL = remainder, BC = quotient
	ex de, hl       ; DE = remainder
	ld l, c
	ld h, b         ; HL = quotient
	pop bc
	ret
	
__div16_done_zero:
	; Divisor is zero: return quotient 0, remainder 0
	xor a
	ld l, a
	ld h, a
	ld e, a
	ld d, a
	pop bc
	ret

; 16-bit modulo (remainder after division)
; Input:  HL = dividend, DE = divisor
; Output: HL = remainder
; Preserves: BC
__mod16:
	push bc
	push de
	
	call __div16    ; HL = quotient, DE = remainder
	
	ex de, hl       ; HL = remainder
	
	pop de
	pop bc
	ret

