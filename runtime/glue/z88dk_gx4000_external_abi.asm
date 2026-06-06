; z88dk_gx4000_external_abi.asm
; Minimal z88dk-facing shim layer over the register-based GX4000 external ABI.
;
; Scope of this first pass:
; - no-argument calls
; - single-argument fastcall-style calls where z88dk passes the argument in HL
;
; This file intentionally does not try to cover multi-argument cdecl/callee
; surfaces yet. The goal is to prove the new exported runtime boundary with the
; least ABI guesswork.

; void cpc_vblank_wait(void)
_cpc_vblank_wait:
	jp ceepcee_abi_gx4000_vblank_wait

; void cpc_asic_unlock(void)
_cpc_asic_unlock:
	jp ceepcee_abi_gx4000_asic_unlock

; void cpc_asic_lock(void)
_cpc_asic_lock:
	jp ceepcee_abi_gx4000_asic_lock

; void cpc_bank_disable(void)
_cpc_bank_disable:
	jp ceepcee_abi_gx4000_bank_disable

; void cpc_ram_bank_reset(void)
_cpc_ram_bank_reset:
	jp ceepcee_abi_gx4000_ram_bank_reset

; void cpc_scroll_disable(void)
_cpc_scroll_disable:
	jp ceepcee_abi_gx4000_scroll_disable

; void cpc_input_poll(void)
_cpc_input_poll:
	jp ceepcee_abi_gx4000_input_poll

; unsigned int cpc_input_up(unsigned int player) __z88dk_fastcall
; fastcall linkage means HL = player id, currently player 0 only.
_cpc_input_up:
	jp ceepcee_abi_gx4000_input_up_hl

; unsigned int cpc_input_up_pressed(unsigned int player) __z88dk_fastcall
; fastcall linkage means HL = player id, currently player 0 only.
_cpc_input_up_pressed:
	jp ceepcee_abi_gx4000_input_up_pressed_hl

; unsigned int cpc_input_down(unsigned int player) __z88dk_fastcall
; fastcall linkage means HL = player id, currently player 0 only.
_cpc_input_down:
	jp ceepcee_abi_gx4000_input_down_hl

; unsigned int cpc_input_down_pressed(unsigned int player) __z88dk_fastcall
; fastcall linkage means HL = player id, currently player 0 only.
_cpc_input_down_pressed:
	jp ceepcee_abi_gx4000_input_down_pressed_hl

; unsigned int cpc_input_left(unsigned int player) __z88dk_fastcall
; fastcall linkage means HL = player id, currently player 0 only.
_cpc_input_left:
	jp ceepcee_abi_gx4000_input_left_hl

; unsigned int cpc_input_left_pressed(unsigned int player) __z88dk_fastcall
; fastcall linkage means HL = player id, currently player 0 only.
_cpc_input_left_pressed:
	jp ceepcee_abi_gx4000_input_left_pressed_hl

; unsigned int cpc_input_right(unsigned int player) __z88dk_fastcall
; fastcall linkage means HL = player id, currently player 0 only.
_cpc_input_right:
	jp ceepcee_abi_gx4000_input_right_hl

; unsigned int cpc_input_right_pressed(unsigned int player) __z88dk_fastcall
; fastcall linkage means HL = player id, currently player 0 only.
_cpc_input_right_pressed:
	jp ceepcee_abi_gx4000_input_right_pressed_hl

; unsigned int cpc_input_button1(unsigned int player) __z88dk_fastcall
; fastcall linkage means HL = player id, currently player 0 only.
_cpc_input_button1:
	jp ceepcee_abi_gx4000_input_button1_hl

; unsigned int cpc_input_button1_pressed(unsigned int player) __z88dk_fastcall
; fastcall linkage means HL = player id, currently player 0 only.
_cpc_input_button1_pressed:
	jp ceepcee_abi_gx4000_input_button1_pressed_hl

; unsigned int cpc_input_button2(unsigned int player) __z88dk_fastcall
; fastcall linkage means HL = player id, currently player 0 only.
_cpc_input_button2:
	jp ceepcee_abi_gx4000_input_button2_hl

; unsigned int cpc_input_button2_pressed(unsigned int player) __z88dk_fastcall
; fastcall linkage means HL = player id, currently player 0 only.
_cpc_input_button2_pressed:
	jp ceepcee_abi_gx4000_input_button2_pressed_hl

; unsigned int cpc_input_start(unsigned int player) __z88dk_fastcall
; fastcall linkage means HL = player id, currently player 0 only.
_cpc_input_start:
	jp ceepcee_abi_gx4000_input_start_hl

; unsigned int cpc_input_start_pressed(unsigned int player) __z88dk_fastcall
; fastcall linkage means HL = player id, currently player 0 only.
_cpc_input_start_pressed:
	jp ceepcee_abi_gx4000_input_start_pressed_hl

; void cpc_border_set(uint8_t ink) __z88dk_fastcall
; fastcall linkage means HL = ink, low byte used.
_cpc_border_set:
	ld a, l
	jp ceepcee_abi_gx4000_border_set_a

; void cpc_bank_select(uint8_t bank_id) __z88dk_fastcall
; fastcall linkage means HL = bank id, low byte used.
_cpc_bank_select:
	ld a, l
	jp ceepcee_abi_gx4000_bank_select_a

; void cpc_ram_bank_select(uint8_t bank_id) __z88dk_fastcall
; fastcall linkage means HL = logical RAM bank id, low byte used.
_cpc_ram_bank_select:
	ld a, l
	jp ceepcee_abi_gx4000_ram_bank_select_a

; void cpc_scroll_set_display_base(uint16_t base_chars) __z88dk_fastcall
; fastcall linkage means HL = coarse scroll offset.
_cpc_scroll_set_display_base:
	jp ceepcee_abi_gx4000_scroll_set_display_base_hl

; void cpc_palette_set(const uint8_t *inks) __z88dk_fastcall
; fastcall linkage means HL = pointer to 16 firmware ink bytes.
_cpc_palette_set:
	jp ceepcee_abi_gx4000_palette_set_hl

; void cpc_palette_set_plus(const uint16_t *colors) __z88dk_fastcall
; fastcall linkage means HL = pointer to 16 little-endian CPC+ ASIC colors.
_cpc_palette_set_plus:
	jp ceepcee_abi_gx4000_palette_set_plus_hl

; void cpc_sprite_palette_set_plus(const uint16_t *colors) __z88dk_fastcall
; fastcall linkage means HL = pointer to 15 little-endian CPC+ ASIC sprite colors.
_cpc_sprite_palette_set_plus:
	jp ceepcee_abi_gx4000_sprite_palette_set_plus_hl

; void cpc_sprite_pixels_set(const unsigned char *pixels) __z88dk_fastcall
; fastcall linkage means HL = pointer to 256 bytes of sprite 0 pixel data.
_cpc_sprite_pixels_set:
	jp ceepcee_abi_gx4000_sprite_pixels_set_hl

; void cpc_sprite_pixels_set_id(unsigned int sprite_id, const unsigned char *pixels) __z88dk_callee
; SDCC callee linkage: caller pushes pixels then sprite_id; callee consumes args.
_cpc_sprite_pixels_set_id:
	pop af
	pop bc
	pop hl
	push af
	ld a, c
	jp ceepcee_abi_gx4000_sprite_pixels_set_ahl

; void cpc_sprite_show(unsigned int sprite_id, unsigned int visible) __z88dk_callee
; SDCC callee linkage: caller pushes visible then sprite_id, callee consumes args.
_cpc_sprite_show:
	pop af
	pop bc
	pop hl
	push af
	ld a, c
	ld e, l
	jp ceepcee_abi_gx4000_sprite_show_ae

; void cpc_sprite_move(unsigned int sprite_id, unsigned int x, unsigned int y) __z88dk_callee
; SDCC callee linkage: caller pushes y, then x, then sprite_id; callee consumes args.
_cpc_sprite_move:
	pop af
	pop bc
	pop hl
	pop de
	push af
	ld a, c
	ld b, h
	ld c, l
	jp ceepcee_abi_gx4000_sprite_move_abcde

; unsigned int cpc_sprite_collides(unsigned int sprite_a, unsigned int sprite_b, unsigned int tolerance) __z88dk_callee
; SDCC callee linkage: caller pushes tolerance, then sprite_b, then sprite_a; callee consumes args.
_cpc_sprite_collides:
	pop af
	pop bc
	pop hl
	pop de
	push af
	ld a, c
	ld e, l
	ex de, hl
	jp ceepcee_abi_gx4000_sprite_collides_aehl

; void cpc_pen_set(unsigned int pen, unsigned int ink) __z88dk_callee
; SDCC callee linkage: caller pushes ink then pen, callee consumes args.
_cpc_pen_set:
	pop af
	pop bc
	pop hl
	push af
	ld a, c
	ld e, l
	jp ceepcee_abi_gx4000_pen_set_ea

; void cpc_scroll_set(unsigned int base_chars, unsigned int pixel_offset) __z88dk_callee
; SDCC callee linkage: caller pushes pixel_offset then base_chars, callee consumes args.
_cpc_scroll_set:
	pop af
	pop bc
	pop hl
	push af
	ld a, c
	jp ceepcee_abi_gx4000_scroll_set_hla

; void cpc_scroll_set_fine(unsigned int x_offset, unsigned int y_offset) __z88dk_callee
; Explicit SCCZ80 callee proof shape: caller pushes x then y, callee consumes args.
_cpc_scroll_set_fine_callee_sccz80:
	pop af
	pop hl
	pop de
	push af
	ld a, e
	ld c, l
	jp ceepcee_abi_gx4000_scroll_set_fine_ac

; void cpc_scroll_set_fine(unsigned int x_offset, unsigned int y_offset) __z88dk_callee
; Explicit SDCC callee proof shape: caller pushes y then x, callee consumes args.
_cpc_scroll_set_fine:
_cpc_scroll_set_fine_callee_sdcc:
	pop af
	pop bc
	pop hl
	push af
	ld a, c
	ld c, l
	jp ceepcee_abi_gx4000_scroll_set_fine_ac
