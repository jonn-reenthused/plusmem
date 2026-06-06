; Runtime-backed GX4000/CPC+ cartridge RAM tester.
; Restores the stable staged/runtime path and keeps the tested banked-RAM logic.

MT_PROFILE_GX4000       equ 2
MT_SCREEN_MODE_0        equ 0
MT_INK_WHITE            equ 13
MT_INK_RED              equ 6

MT_BANK_LIMIT_64K       equ 0
MT_BANK_LIMIT_128K      equ 4
MT_BANK_LIMIT_256K      equ 8

MT_MARKER_A             equ $69
MT_MARKER_B             equ $96
MT_ADDR_XOR_SEED        equ $5A

txt_set_graphic equ $bb63
gra_move_absolute equ $bbc0
txt_set_matrix equ $bba8
txt_set_m_table equ $bbab
gra_wr_char equ $bbfc
scr_set_mode equ $bc0e

main:
	call mt_init_runtime
.loop:
	call mt_run_suite
	call mt_wait_rerun_release
	call mt_wait_rerun_press
	jr .loop

SetPalette:
	ld bc,$7fb8	;Page in PLUS registers	
	out (c),c	;(ASIC rambank at &4000-&7FFF)
	
	ex de,hl	;Swap the palette to DE
	ld hl,$6400	;start of CPC Plus Palette
	
	add a		;Double palette number (2 bytes per entry)
	add l
	ld l,a

	ld (hl),e	;Write the palette data to the registers
	inc hl
	ld (hl),d
 
	ex de,hl
	ld bc,$7fa0	;Page out PLUS registers
	out (c),c
	ret

mt_init_runtime:
	ld hl, MT_PROFILE_GX4000
	ld (__cpc_init_arg_0), hl
	ld hl, MT_SCREEN_MODE_0
	ld (__cpc_init_arg_1), hl
	call cpc_init
	call SetPalette
	ld a, MT_INK_WHITE
	call mt_set_text_ink_a
	ret

mt_run_suite:
	call cpc_text_clear
	ld a, MT_INK_WHITE
	call mt_set_text_ink_a
	ld a, 1
	ld e, 1
	ld hl, mt_str_title
	call mt_print_at
	ld a, 1
	ld e, 2
	ld hl, mt_str_title2
	call mt_print_at
	ld a, 1
	ld e, 4
	ld hl, mt_str_detecting
	call mt_print_at
	call mt_detect_memory
	call mt_render_detected_memory
	call mt_clear_results
	call mt_run_all_tests
	jr c, .passed
	call mt_render_failure
	ret
.passed:
	ld a, 1
	ld e, 17
	ld hl, mt_str_all_passed
	call mt_print_at
	ld a, 1
	ld e, 18
	ld hl, mt_str_press_start
	call mt_print_at
	ret

mt_wait_rerun_release:
.loop:
	call cpc_vblank_wait
	call mt_poll_rerun_input
	ld a, h
	or l
	jr nz, .loop
	ret

mt_wait_rerun_press:
.loop:
	call cpc_vblank_wait
	call mt_poll_rerun_input
	ld a, h
	or l
	jr z, .loop
	ret

mt_poll_rerun_input:
	call cpc_input_poll
	xor a
	ld (__cpc_input_button1_arg_0), a
	ld (__cpc_input_button1_arg_0+1), a
	call cpc_input_button1
	ld a, h
	or l
	jr nz, .pressed
	xor a
	ld (__cpc_input_button2_arg_0), a
	ld (__cpc_input_button2_arg_0+1), a
	call cpc_input_button2
	ld a, h
	or l
	jr nz, .pressed
	call mt_space_pressed
	ret
.pressed:
	ld hl, 1
	ret

mt_space_pressed:
	push af
	push bc
	push de
	xor a
	di
	ld bc, $F782
	out (c), c
	ld bc, $F40E
	ld e, b
	out (c), c
	ld bc, $F6C0
	ld d, b
	out (c), c
	out (c), a
	ld bc, $F792
	out (c), c
	ld b, d
	ld c, $4A
	ld a, $45
	out (c), a
	ld b, e
	in a, (c)
	ld bc, $F782
	out (c), c
	ei
	cpl
	and $80
	ld hl, 0
	jr z, .done
	ld hl, 1
.done:
	pop de
	pop bc
	pop af
	ret

mt_set_text_ink_a:
	push hl
	ld l, a
	ld h, 0
	ld (__cpc_text_set_ink_arg_0), hl
	call cpc_text_set_ink
	pop hl
	ret

mt_hex_nibble_to_ascii:
	and $0F
	add a, '0'
	cp ':'
	jr c, .done
	add a, 7
.done:
	ret

mt_format_byte_hex_a:
	push af
	rrca
	rrca
	rrca
	rrca
	call mt_hex_nibble_to_ascii
	ld (hl), a
	inc hl
	pop af
	call mt_hex_nibble_to_ascii
	ld (hl), a
	ret

mt_format_word_hex_de:
	push af
	ld a, d
	call mt_format_byte_hex_a
	inc hl
	ld a, e
	call mt_format_byte_hex_a
	pop af
	ret

mt_prepare_failure_details:
	ld de, (mt_failure_offset)
	ld hl, mt_str_fail_addr_value + 4
	call mt_format_word_hex_de
	ld a, (mt_failure_expected)
	ld hl, mt_str_fail_exp_value + 4
	call mt_format_byte_hex_a
	ld a, (mt_failure_actual)
	ld hl, mt_str_fail_act_value + 4
	call mt_format_byte_hex_a
	ret

mt_copy_string:
	ld a, (hl)
	ld (de), a
	inc hl
	inc de
	or a
	jr nz, mt_copy_string
	ret

mt_prepare_phase_line:
	ld a, (mt_active_bank)
	add a, '0'
	ld (mt_str_phase_line + 9), a
	ld hl, (mt_active_test_ptr)
	ld de, mt_str_phase_line + 11
	call mt_copy_string
	ret

mt_prepare_pass_line:
	ld a, (mt_active_bank)
	add a, '0'
	ld (mt_str_pass_line + 10), a
	ret

mt_prepare_fail_line:
	ld a, (mt_failure_bank)
	add a, '0'
	ld (mt_str_fail_line + 10), a
	ld hl, (mt_failure_test_ptr)
	ld de, mt_str_fail_line + 12
	call mt_copy_string
	ret

mt_print_at:
	push af
	push de
	push hl
	ld l, a
	ld h, 0
	ld (__cpc_text_print_at_arg_0), hl
	ld l, e
	ld h, 0
	ld (__cpc_text_print_at_arg_1), hl
	pop hl
	ld (__cpc_text_print_at_arg_2), hl
	call cpc_text_print_at
	pop de
	pop af
	ret

mt_set_ram_bank_a:
	push hl
	ld l, a
	ld h, 0
	ld (__cpc_ram_bank_select_arg_0), hl
	call cpc_ram_bank_select
	pop hl
	ret

mt_clear_results:
	ld b, 7
.line_loop:
	ld a, 1
	ld e, b
	ld hl, mt_str_blank
	call mt_print_at
	inc b
	ld a, b
	cp 22
	jr nz, .line_loop
	ret

mt_render_detected_memory:
	ld a, (mt_highest_bank)
	cp MT_BANK_LIMIT_256K
	jr z, .is_256
	cp MT_BANK_LIMIT_128K
	jr z, .is_128
	ld hl, mt_str_detected_64
	jr .render
.is_128:
	ld hl, mt_str_detected_128
	jr .render
.is_256:
	ld hl, mt_str_detected_256
.render:
	ld a, 1
	ld e, 5
	call mt_print_at
	ret

mt_show_phase:
	ld (mt_active_bank), a
	ld (mt_active_test_ptr), hl
	call mt_prepare_phase_line
	ld a, 1
	ld e, 6
	ld hl, mt_str_phase_line
	call mt_print_at
	ret

mt_detect_memory:
	ld a, 1
	ld (mt_bank_present + 0), a
	xor a
	ld (mt_highest_bank), a
	ld b, 1
.detect_128_loop:
	ld a, 0
	call mt_detect_bank_independent_from_b
	ld a, c
	ld hl, mt_bank_present
	ld e, b
	ld d, 0
	add hl, de
	ld (hl), a
	inc b
	ld a, b
	cp 5
	jr nz, .detect_128_loop
	ld b, 5
.detect_256_loop:
	ld a, b
	sub 4
	call mt_detect_bank_independent_from_b
	ld a, c
	ld hl, mt_bank_present
	ld e, b
	ld d, 0
	add hl, de
	ld (hl), a
	inc b
	ld a, b
	cp 9
	jr nz, .detect_256_loop
	ld a, (mt_bank_present + 8)
	or a
	jr z, .not_256
	ld a, MT_BANK_LIMIT_256K
	ld (mt_highest_bank), a
	call cpc_ram_bank_reset
	ret
.not_256:
	ld a, (mt_bank_present + 4)
	or a
	jr z, .is_64
	ld a, MT_BANK_LIMIT_128K
	ld (mt_highest_bank), a
	call cpc_ram_bank_reset
	ret
.is_64:
	xor a
	ld (mt_highest_bank), a
	call cpc_ram_bank_reset
	ret

mt_detect_bank_independent_from_b:
	push af
	push bc
	call mt_set_ram_bank_a
	ld a, ($4000)
	ld (mt_saved_ref_0), a
	ld a, ($7FFF)
	ld (mt_saved_ref_1), a
	ld a, MT_MARKER_A
	ld ($4000), a
	ld a, MT_MARKER_B
	ld ($7FFF), a
	ld a, b
	call mt_set_ram_bank_a
	ld a, ($4000)
	ld (mt_saved_test_0), a
	ld a, ($7FFF)
	ld (mt_saved_test_1), a
	ld a, (mt_saved_test_0)
	cpl
	ld ($4000), a
	ld a, (mt_saved_test_1)
	cpl
	ld ($7FFF), a
	pop bc
	pop af
	push af
	call mt_set_ram_bank_a
	ld a, ($4000)
	cp MT_MARKER_A
	jr nz, .aliased
	ld a, ($7FFF)
	cp MT_MARKER_B
	jr nz, .aliased
	ld c, 1
	jr .restore
.aliased:
	ld c, 0
.restore:
	ld a, (mt_saved_ref_0)
	ld ($4000), a
	ld a, (mt_saved_ref_1)
	ld ($7FFF), a
	pop af
	push bc
	ld a, b
	call mt_set_ram_bank_a
	ld a, (mt_saved_test_0)
	ld ($4000), a
	ld a, (mt_saved_test_1)
	ld ($7FFF), a
	call cpc_ram_bank_reset
	pop bc
	ret

mt_run_all_tests:
	ld b, 0
.bank_loop:
	ld a, (mt_highest_bank)
	cp b
	jr c, .done
	ld hl, mt_bank_present
	ld e, b
	ld d, 0
	add hl, de
	ld a, (hl)
	or a
	jr z, .next_bank
	ld a, b
	push bc
	call mt_test_bank
	jr nc, .bank_fail
	pop bc
.next_bank:
	inc b
	jr .bank_loop
.bank_fail:
	pop bc
	or a
	ret
.done:
	scf
	ret

mt_test_bank:
	ld (mt_active_bank), a
	push af
	ld hl, mt_str_test_zero
	ld d, 0
	call mt_run_constant_test_d
	jr nc, .fail
	pop af
	push af
	ld hl, mt_str_test_ff
	ld d, $FF
	call mt_run_constant_test_d
	jr nc, .fail
	pop af
	push af
	ld hl, mt_str_test_chk
	ld d, $55
	ld e, $AA
	call mt_run_checker_test
	jr nc, .fail
	pop af
	push af
	ld hl, mt_str_test_addr
	call mt_run_address_test
	jr nc, .fail
	pop af
	push af
	ld hl, mt_str_test_walk
	call mt_run_walking_test
	jr nc, .fail
	pop af
	call mt_prepare_pass_line
	ld a, 1
	ld e, 8
	ld hl, mt_str_pass_line
	call mt_print_at
	scf
	ret
.fail:
	pop af
	or a
	ret

mt_run_constant_test_d:
	push af
	push bc
	push de
	push hl
	call mt_show_phase
	pop hl
	pop de
	pop bc
	pop af
	call mt_set_ram_bank_a
	ld hl, $4000
.fill_loop:
	ld (hl), d
	inc hl
	ld a, h
	cp $80
	jr nz, .fill_loop
	ld hl, $4000
.verify_loop:
	ld a, (hl)
	cp d
	jr nz, mt_record_fail_constant
	inc hl
	ld a, h
	cp $80
	jr nz, .verify_loop
	call cpc_ram_bank_reset
	scf
	ret

mt_record_fail_constant:
	ld (mt_failure_offset), hl
	ld a, d
	ld (mt_failure_expected), a
	ld a, (hl)
	ld (mt_failure_actual), a
	ld a, (mt_active_bank)
	ld (mt_failure_bank), a
	ld hl, (mt_active_test_ptr)
	ld (mt_failure_test_ptr), hl
	call cpc_ram_bank_reset
	or a
	ret

mt_run_checker_test:
	push af
	push bc
	push de
	push hl
	call mt_show_phase
	pop hl
	pop de
	pop bc
	pop af
	call mt_set_ram_bank_a
	ld hl, $4000
.fill_chk:
	bit 0, l
	jr z, .use_even
	ld a, e
	jr .store_chk
.use_even:
	ld a, d
.store_chk:
	ld (hl), a
	inc hl
	ld a, h
	cp $80
	jr nz, .fill_chk
	ld hl, $4000
.verify_chk:
	bit 0, l
	jr z, .expect_even
	ld a, e
	jr .compare_chk
.expect_even:
	ld a, d
.compare_chk:
	cp (hl)
	jr nz, .fail
	inc hl
	ld a, h
	cp $80
	jr nz, .verify_chk
	call cpc_ram_bank_reset
	scf
	ret
.fail:
	ld (mt_failure_offset), hl
	ld (mt_failure_expected), a
	ld a, (hl)
	ld (mt_failure_actual), a
	ld a, (mt_active_bank)
	ld (mt_failure_bank), a
	ld hl, (mt_active_test_ptr)
	ld (mt_failure_test_ptr), hl
	call cpc_ram_bank_reset
	or a
	ret

mt_run_address_test:
	push af
	push bc
	push de
	push hl
	call mt_show_phase
	pop hl
	pop de
	pop bc
	pop af
	call mt_set_ram_bank_a
	ld hl, $4000
.fill_addr:
	ld a, l
	xor h
	xor MT_ADDR_XOR_SEED
	ld (hl), a
	inc hl
	ld a, h
	cp $80
	jr nz, .fill_addr
	ld hl, $4000
.verify_addr:
	ld a, l
	xor h
	xor MT_ADDR_XOR_SEED
	cp (hl)
	jr nz, .fail
	inc hl
	ld a, h
	cp $80
	jr nz, .verify_addr
	call cpc_ram_bank_reset
	scf
	ret
.fail:
	ld (mt_failure_offset), hl
	ld (mt_failure_expected), a
	ld a, (hl)
	ld (mt_failure_actual), a
	ld a, (mt_active_bank)
	ld (mt_failure_bank), a
	ld hl, (mt_active_test_ptr)
	ld (mt_failure_test_ptr), hl
	call cpc_ram_bank_reset
	or a
	ret

mt_run_walking_test:
	push af
	push bc
	push de
	push hl
	call mt_show_phase
	pop hl
	pop de
	pop bc
	pop af
	ld d, 1
.pattern_loop:
	call mt_set_ram_bank_a
	ld hl, $4000
.fill_walk:
	ld (hl), d
	inc hl
	ld a, h
	cp $80
	jr nz, .fill_walk
	ld hl, $4000
.verify_walk:
	ld a, (hl)
	cp d
	jr nz, .fail
	inc hl
	ld a, h
	cp $80
	jr nz, .verify_walk
	ld a, d
	add a, a
	ld d, a
	jr nz, .pattern_loop
	call cpc_ram_bank_reset
	scf
	ret
.fail:
	ld (mt_failure_offset), hl
	ld a, d
	ld (mt_failure_expected), a
	ld a, (hl)
	ld (mt_failure_actual), a
	ld a, (mt_active_bank)
	ld (mt_failure_bank), a
	ld hl, (mt_active_test_ptr)
	ld (mt_failure_test_ptr), hl
	call cpc_ram_bank_reset
	or a
	ret

mt_render_failure:
	call mt_prepare_failure_details
	call mt_prepare_fail_line
	;ld a, MT_INK_WHITE
	;call mt_set_text_ink_a
	;ld a, 1
	;ld e, 17
	;ld hl, mt_str_blank
	;call mt_print_at
	;ld a, 1
	;ld e, 18
	;ld hl, mt_str_blank
	;call mt_print_at
	;ld a, 1
	;ld e, 19
	;ld hl, mt_str_blank
	;call mt_print_at
	;ld a, 1
	;ld e, 20
	;ld hl, mt_str_blank
	;call mt_print_at
	;ld a, 1
	;ld e, 21
	;ld hl, mt_str_blank
	;call mt_print_at
	ld a, 1
	ld e, 17
	ld a, MT_INK_RED
	call mt_set_text_ink_a
	ld hl, mt_str_fail_line
	call mt_print_at
	ld a, MT_INK_WHITE
	call mt_set_text_ink_a
	ld a, 6
	ld e, 17
	ld hl, mt_str_fail_line + 5
	call mt_print_at
	ld a, 1
	ld e, 18
	ld hl, mt_str_fail_addr_value
	call mt_print_at
	ld a, 1
	ld e, 19
	ld hl, mt_str_fail_exp_value
	call mt_print_at
	ld a, 1
	ld e, 20
	ld hl, mt_str_fail_act_value
	call mt_print_at
	ld a, 1
	ld e, 21
	ld hl, mt_str_press_start
	call mt_print_at
	ret

mt_active_bank:
	defb 0
mt_saved_ref_0:
	defb 0
mt_saved_ref_1:
	defb 0
mt_saved_test_0:
	defb 0
mt_saved_test_1:
	defb 0
mt_highest_bank:
	defb 0
mt_failure_bank:
	defb 0
mt_failure_expected:
	defb 0
mt_failure_actual:
	defb 0
mt_bank_present:
	defs 9, 0
mt_failure_offset:
	defw 0
mt_active_test_ptr:
	defw 0
mt_failure_test_ptr:
	defw 0

mt_str_bank_digit:
	defb '0', 0
mt_str_blank:
	defb ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' '
	defb ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' '
	defb ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' '
	defb 0
mt_str_title:
	defb 'CPC+/GX4000 MEMORY TEST', 0
mt_str_title2:
	defb '2026 JOHNNY BLANCHARD', 0
mt_str_detecting:
	defb 'DETECTING BANKED RAM', 0
mt_str_detected_64:
	defb 'DETECTED RAM: 64K', 0
mt_str_detected_128:
	defb 'DETECTED RAM: 128K', 0
mt_str_detected_256:
	defb 'DETECTED RAM: 256K', 0
mt_str_phase_line:
	defb 'RUN BANK 0 '
	defs 20, ' '
	defb 0
mt_str_pass_line:
	defb 'PASS BANK 0', 0
mt_str_fail_line:
	defb 'FAIL BANK 0 '
	defs 20, ' '
	defb 0
mt_str_all_passed:
	defb 'ALL TESTS PASSED', 0
mt_str_press_start:
	defb 'PRESS BUTTON 1/2 OR SPACE', 0
mt_str_test_zero:
	defb 'ZERO   ', 0
mt_str_test_ff:
	defb 'ONES   ', 0
mt_str_test_chk:
	defb 'CHECK', 0
mt_str_test_addr:
	defb 'ADDR   ', 0
mt_str_test_walk:
	defb 'WALK   ', 0
mt_str_fail_addr_value:
	defb 'ADR ', '0', '0', '0', '0', 0
mt_str_fail_exp_value:
	defb 'EXP ', '0', '0', 0
mt_str_fail_act_value:
	defb 'ACT ', '0', '0', 0
