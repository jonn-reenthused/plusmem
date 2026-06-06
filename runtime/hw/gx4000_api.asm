; gx4000_api.asm
; GX4000 Hardware API Implementation for CeePCee
; Implements the public cpc_* functions with memory-based argument passing

; Mutable GX4000 runtime state lives in a reserved RAM block within the staged
; executable image. Preserve the historical offsets so existing code and tests
; keep their layout assumptions without aliasing executable bytes.
__gx4000_runtime_ram_base: equ __gx4000_runtime_storage - $A500
__gx4000_input_state: equ __gx4000_runtime_ram_base + $A700
__gx4000_prev_input_state: equ __gx4000_runtime_ram_base + $A701
__gx4000_split_enabled: equ __gx4000_runtime_ram_base + $A706
__gx4000_split_line: equ __gx4000_runtime_ram_base + $A707
__gx4000_split_top_raw: equ __gx4000_runtime_ram_base + $A708
__gx4000_split_bottom_raw: equ __gx4000_runtime_ram_base + $A70A
__gx4000_sprite_state: equ __gx4000_runtime_ram_base + $A740
__gx4000_psg_mixer: equ __gx4000_runtime_ram_base + $A780
__gx4000_sprite_upload_stage: equ __gx4000_runtime_ram_base + $A800

; External register-ABI entrypoints for non-CeePCee callers.
; These labels are intended as a stable boundary for future foreign-compiler
; shims. They delegate to the real helper bodies below and do not depend on
; __cpc_*_arg_* slots.
ceepcee_abi_gx4000_border_set_a:
	jp __gx4000_border_set_a

ceepcee_abi_gx4000_pen_set_ea:
	jp __gx4000_pen_set_ea

ceepcee_abi_gx4000_palette_set_hl:
	jp __gx4000_palette_set_hl

ceepcee_abi_gx4000_palette_set_plus_hl:
	jp __gx4000_palette_set_plus_hl

ceepcee_abi_gx4000_sprite_palette_set_plus_hl:
	jp __gx4000_sprite_palette_set_plus_hl

ceepcee_abi_gx4000_sprite_pixels_set_hl:
	jp __gx4000_sprite_pixels_set_hl

ceepcee_abi_gx4000_sprite_pixels_set_ahl:
	jp __gx4000_sprite_pixels_set_ahl

ceepcee_abi_gx4000_sprite_show_ae:
	jp __gx4000_sprite_show_ae

ceepcee_abi_gx4000_sprite_move_abcde:
	jp __gx4000_sprite_move_abcde

ceepcee_abi_gx4000_scroll_set_display_base_hl:
	jp __gx4000_scroll_set_display_base_hl

ceepcee_abi_gx4000_scroll_set_fine_ac:
	jp __gx4000_scroll_set_fine_ac

ceepcee_abi_gx4000_scroll_disable:
	jp __gx4000_scroll_disable

ceepcee_abi_gx4000_scroll_set_hla:
	jp __gx4000_scroll_set_hla

ceepcee_abi_gx4000_vblank_wait:
	jp __gx4000_vblank_wait

ceepcee_abi_gx4000_input_poll:
	jp cpc_input_poll

ceepcee_abi_gx4000_input_up_hl:
	jp cpc_input_up

ceepcee_abi_gx4000_input_up_pressed_hl:
	jp cpc_input_up_pressed

ceepcee_abi_gx4000_input_down_hl:
	jp cpc_input_down

ceepcee_abi_gx4000_input_down_pressed_hl:
	jp cpc_input_down_pressed

ceepcee_abi_gx4000_input_left_hl:
	jp cpc_input_left

ceepcee_abi_gx4000_input_left_pressed_hl:
	jp cpc_input_left_pressed

ceepcee_abi_gx4000_input_right_hl:
	jp cpc_input_right

ceepcee_abi_gx4000_input_right_pressed_hl:
	jp cpc_input_right_pressed

ceepcee_abi_gx4000_input_button1_hl:
	jp cpc_input_button1

ceepcee_abi_gx4000_input_button1_pressed_hl:
	jp cpc_input_button1_pressed

ceepcee_abi_gx4000_input_button2_hl:
	jp cpc_input_button2

ceepcee_abi_gx4000_input_button2_pressed_hl:
	jp cpc_input_button2_pressed

ceepcee_abi_gx4000_input_start_hl:
	jp cpc_input_start

ceepcee_abi_gx4000_input_start_pressed_hl:
	jp cpc_input_start_pressed

ceepcee_abi_gx4000_sprite_collides_aehl:
	jp __gx4000_sprite_collides_aehl

ceepcee_abi_gx4000_bank_select_a:
	jp __gx4000_bank_select_a

ceepcee_abi_gx4000_bank_disable:
	jp __gx4000_bank_disable

ceepcee_abi_gx4000_ram_bank_select_a:
	jp __gx4000_ram_bank_select_a

ceepcee_abi_gx4000_ram_bank_reset:
	jp __gx4000_ram_bank_reset

ceepcee_abi_gx4000_asic_unlock:
	jp __gx4000_asic_unlock

ceepcee_abi_gx4000_asic_lock:
	jp __gx4000_asic_lock

__gx4000_border_set_a:
	call __gx4000_palette_hw_from_firmware
	or $40
	ld bc, $7F10
	out (c), c
	ld c, a
	out (c), c
	ret

__gx4000_pen_set_ea:
	and $0F
	ld d, a
	ld a, e
	call __gx4000_palette_hw_from_firmware
	or $40
	ld e, a
	ld a, d
	ld c, a
	ld b, $7F
	out (c), c
	ld a, e
	ld c, a
	out (c), c
	ret

__gx4000_palette_set_hl:
	ld e, 0
.palette_loop:
	ld a, e
	ld c, a
	ld b, $7F
	out (c), c
	ld a, (hl)
	call __gx4000_palette_hw_from_firmware
	or $40
	ld c, a
	out (c), c
	inc hl
	inc e
	ld a, e
	cp 16
	jr nz, .palette_loop
	ret

__gx4000_palette_set_plus_hl:
	push af
	push bc
	push de
	push hl

	call __gx4000_unlock_asic
	call __gx4000_pagein_asic
	pop hl
	ld de, $6400
	ld bc, 16*2
	ldir
	call __gx4000_pageout_asic

	pop de
	pop bc
	pop af
	ret

__gx4000_sprite_palette_set_plus_hl:
	push af
	push bc
	push de
	push hl

	ld de, __gx4000_sprite_upload_stage
	ld bc, 15*2
	ldir

	call __gx4000_unlock_asic
	call __gx4000_pagein_asic
	ld hl, __gx4000_sprite_upload_stage
	ld de, $6422
	ld bc, 15*2
	ldir
	call __gx4000_pageout_asic

	pop hl
	pop de
	pop bc
	pop af
	ret

__gx4000_sprite_pixels_set_hl:
	xor a
	jp __gx4000_sprite_pixels_set_ahl

__gx4000_sprite_pixels_set_ahl:
	push af
	push bc
	push de
	push hl

	ld de, __gx4000_sprite_upload_stage
	ld bc, $0100
	ldir

	call __gx4000_unlock_asic
	call __gx4000_pagein_asic
	pop hl
	pop de
	pop bc
	pop af
	push af
	push bc
	push de
	push hl
	ld hl, __gx4000_sprite_upload_stage
	and 0x0F
	add a, $40
	ld d, a
	ld e, 0
	ld bc, $0100
	ldir
	call __gx4000_pageout_asic

	pop hl
	pop de
	pop bc
	pop af
	ret

cpc_border_set:
	push af
	push bc
	push hl

	ld hl, (__cpc_border_set_arg_0)
	ld a, l
	call __gx4000_border_set_a

	pop hl
	pop bc
	pop af
	ret

cpc_pen_set:
	push af
	push bc
	push de
	push hl

	ld hl, (__cpc_pen_set_arg_0)
	ld a, l
	ld e, a

	ld hl, (__cpc_pen_set_arg_1)
	ld a, l
	call __gx4000_pen_set_ea

	pop hl
	pop de
	pop bc
	pop af
	ret

cpc_palette_set:
	push af
	push bc
	push de
	push hl

	ld hl, (__cpc_palette_set_arg_0)
	call __gx4000_palette_set_hl

	pop hl
	pop de
	pop bc
	pop af
	ret

cpc_sprite_palette_set_plus:
	push af
	push bc
	push de
	push hl

	ld hl, (__cpc_sprite_palette_set_plus_arg_0)
	call __gx4000_sprite_palette_set_plus_hl

	pop hl
	pop de
	pop bc
	pop af
	ret

cpc_sprite_pixels_set:
	push af
	push bc
	push de
	push hl

	ld hl, (__cpc_sprite_pixels_set_arg_0)
	call __gx4000_sprite_pixels_set_hl

	pop hl
	pop de
	pop bc
	pop af
	ret

cpc_sprite_pixels_set_id:
	push af
	push bc
	push de
	push hl

	ld hl, (__cpc_sprite_pixels_set_id_arg_0)
	ld a, l
	ld hl, (__cpc_sprite_pixels_set_id_arg_1)
	call __gx4000_sprite_pixels_set_ahl

	pop hl
	pop de
	pop bc
	pop af
	ret

__gx4000_anim_counter: equ __gx4000_runtime_ram_base + $A781
__gx4000_text_cursor_x: equ __gx4000_runtime_ram_base + $A782
__gx4000_text_cursor_y: equ __gx4000_runtime_ram_base + $A783
__gx4000_font_id: equ __gx4000_runtime_ram_base + $A784
__gx4000_music_tempo: equ __gx4000_runtime_ram_base + $A785
__gx4000_music_counter: equ __gx4000_runtime_ram_base + $A786
__gx4000_music_steps: equ __gx4000_runtime_ram_base + $A787
__gx4000_music_index: equ __gx4000_runtime_ram_base + $A788
__gx4000_music_periods_ptr: equ __gx4000_runtime_ram_base + $A789
__gx4000_music_volumes_ptr: equ __gx4000_runtime_ram_base + $A78B
__gx4000_text_origin_x: equ __gx4000_runtime_ram_base + $A78D
__gx4000_text_origin_y: equ __gx4000_runtime_ram_base + $A78E
__gx4000_screen_mode: equ __gx4000_runtime_ram_base + $A78F
__gx4000_text_scratch: equ __gx4000_runtime_ram_base + $A790
__gx4000_raster_enabled: equ __gx4000_runtime_ram_base + $A7C0
__gx4000_raster_pen: equ __gx4000_runtime_ram_base + $A7C4
__gx4000_raster_start_line: equ __gx4000_runtime_ram_base + $A7C8
__gx4000_raster_count: equ __gx4000_runtime_ram_base + $A7CC
__gx4000_asic_unlocked: equ __gx4000_runtime_ram_base + $A7CD
__gx4000_text_paper_ink: equ __gx4000_runtime_ram_base + $A7CE
__gx4000_text_glyph_ink: equ __gx4000_runtime_ram_base + $A7CF
__gx4000_raster_colors_ptr: equ __gx4000_runtime_ram_base + $A7D0
__gx4000_music_paused: equ __gx4000_runtime_ram_base + $A7D2
__gx4000_text_palette_override_enabled: equ __gx4000_runtime_ram_base + $A7D3
__gx4000_current_bank: equ __gx4000_runtime_ram_base + $A7D4
__gx4000_font_prev_bank: equ __gx4000_runtime_ram_base + $A7D5
__gx4000_text_highlight_ink: equ __gx4000_runtime_ram_base + $A7D6
__gx4000_text_style_id: equ __gx4000_runtime_ram_base + $A7D7
__gx4000_im2_table: equ __gx4000_runtime_ram_base + $A500
__gx4000_im2_handler: equ __gx4000_runtime_ram_base + $A5A5

	IFDEF __CEEPCEE_FORWARDED_DEFAULT_FONT_SOURCE
__gx4000_runtime_font_source: equ __CEEPCEE_FORWARDED_DEFAULT_FONT_SOURCE
	ELSE
	IFDEF __GX4000_DEFAULT_FONT_SOURCE
__gx4000_runtime_font_source: equ __GX4000_DEFAULT_FONT_SOURCE
	ELSE
__gx4000_runtime_font_source: equ 1
	ENDIF
	ENDIF

	IFDEF __CEEPCEE_FORWARDED_DEFAULT_FONT_BANK_ID
__gx4000_runtime_font_bank_id: equ __CEEPCEE_FORWARDED_DEFAULT_FONT_BANK_ID
	ELSE
	IFDEF __GX4000_DEFAULT_FONT_BANK_ID
__gx4000_runtime_font_bank_id: equ __GX4000_DEFAULT_FONT_BANK_ID
	ELSE
__gx4000_runtime_font_bank_id: equ 0
	ENDIF
	ENDIF

	IFDEF __CEEPCEE_CART_BANK_BASE_ID
__ceepcee_cart_bank_base_id: equ __CEEPCEE_CART_BANK_BASE_ID
	ELSE
__ceepcee_cart_bank_base_id: equ 0
	ENDIF

; =============================================================================
; cpc_init(uint16_t profile, uint16_t flags)
; Arguments: __cpc_init_arg_0 = profile, __cpc_init_arg_1 = flags
; Returns: HL = status (0 = success)
; =============================================================================
cpc_init:
	push af
	push bc
	push de
	push hl

	; Clear runtime input/sprite state buffers.
	ld hl, __gx4000_input_state
	xor a
	ld b, 64
.init_state:
	ld (hl), a
	inc hl
	djnz .init_state

	; Default PSG mixer (all channels off until requested).
	ld a, $3F
	ld (__gx4000_psg_mixer), a
	xor a
	ld (__gx4000_anim_counter), a
	ld (__gx4000_text_cursor_x), a
	ld (__gx4000_text_cursor_y), a
	ld (__gx4000_text_origin_x), a
	ld (__gx4000_text_origin_y), a
	ld (__gx4000_font_id), a
	ld (__gx4000_music_counter), a
	ld (__gx4000_music_steps), a
	ld (__gx4000_music_index), a
	ld (__gx4000_music_paused), a
	ld hl, 0
	ld (__gx4000_music_periods_ptr), hl
	ld (__gx4000_music_volumes_ptr), hl
	ld (__gx4000_scroll_offset_chars), hl
	xor a
	ld (__gx4000_scroll_fine_x), a
	ld (__gx4000_scroll_fine_y), a
	ld (__gx4000_scroll_enabled), a
	ld (__gx4000_split_enabled), a
	ld (__gx4000_split_line), a
	ld hl, 0
	ld (__gx4000_split_top_raw), hl
	ld (__gx4000_split_bottom_raw), hl
	xor a
	ld hl, __gx4000_raster_enabled
	ld (hl), a
	ld de, __gx4000_raster_enabled+1
	ld bc, __cpc_text_render_font_source - __gx4000_raster_enabled
	ldir
	xor a
	ld (__gx4000_text_paper_ink), a
	ld a, 13
	ld (__gx4000_text_glyph_ink), a
	ld a, 6
	ld (__gx4000_text_highlight_ink), a
	xor a
	ld (__gx4000_text_style_id), a
	ld a, 1
	ld (__gx4000_text_palette_override_enabled), a
	ld a, 6
	ld (__gx4000_music_tempo), a
	ld hl, (__cpc_init_arg_1)
	ld a, l
	and 0x03
	cp 0x03
	jr c, .have_screen_mode
	xor a
.have_screen_mode:
	ld (__gx4000_screen_mode), a
	call __gx4000_rom_mapping_disable
	call __gx4000_screen_palette_init

	; Use a deterministic screen palette so bitmap/tile rendering does not depend
	; on the boot palette state. Text rendering can still override pens later.

	; Unlock CPC+ features once at init time using the reference ASIC sequence.
	di
	ld b, $BC
	ld hl, __gx4000_unlock_sequence
	ld e, 17
.init_unlock_loop:
	ld a, (hl)
	out (c), a
	inc hl
	dec e
	jr nz, .init_unlock_loop
	ld a, 1
	ld (__gx4000_asic_unlocked), a
	ei

	; Use the standard CPC IM1 EI:RET stub so HALT-based raster timing can
	; safely wake without jumping into firmware.
	di
	im 1
	ld hl, $C9FB
	ld ($0038), hl

	; Restore a standard CPC display geometry and screen base at &C000.
	ld hl, __gx4000_default_crtc_vals
	ld bc, $BC00
.init_crtc_loop:
	out (c), c
	inc b
	ld a, (hl)
	out (c), a
	dec b
	inc hl
	inc c
	ld a, c
	cp 14
	jr nz, .init_crtc_loop

	; Clear visible bitmap RAM so startup does not show stale VRAM contents.
	ld hl, $C000
	ld de, $C001
	xor a
	ld (hl), a
	ld bc, $3FFF
	ldir

	; Clear cached sprite state so hidden sprites never collide accidentally.
	ld hl, __gx4000_sprite_state
	ld de, __gx4000_sprite_state + 1
	xor a
	ld (hl), a
	ld bc, (16 * 8) - 1
	ldir

	; Mirror sprite 0 state in runtime table.
	ld hl, __gx4000_sprite_state
	inc hl
	inc hl
	ld (hl), 100
	inc hl
	ld (hl), 0
	inc hl
	ld (hl), 100
	inc hl
	ld (hl), 0

	IFNDEF __GX4000_DISABLE_DEFAULT_STAGE_SPRITES
	call __gx4000_sprite_hw_init
	ENDIF

	ei

	pop hl
	pop de
	pop bc
	pop af
	ld hl, 0
	ret

; cpc_vblank_wait(void)
; Interrupt-paced frame wait. When a raster band is active, the raster helper
; arms the programmable raster line and waits for that interrupt. Otherwise we
; wait on the regular CPC interrupt so callers stay phase-locked to display time.
; =============================================================================
__gx4000_vblank_wait:
	push bc
	push af

	ld a, (__gx4000_split_enabled)
	or a
	jr z, .check_raster
	ld a, (__gx4000_scroll_enabled)
	or a
	jr z, .check_raster
	call __gx4000_wait_vsync_start
	call __gx4000_wait_vsync_end
	call __gx4000_apply_scroll_state
	call __gx4000_pagein_asic
	ld a, (__gx4000_split_line)
	ld ($6800), a
	call __gx4000_pageout_asic
	halt
	defs 16
	call __gx4000_pagein_asic
	xor a
	ld ($6804), a
	call __gx4000_pageout_asic
	call __gx4000_wait_vsync_start
	call __gx4000_wait_vsync_end
	jr .after_wait

.check_raster:

	ld a, (__gx4000_raster_enabled)
	or a
	jr nz, .have_raster
	ld a, (__gx4000_raster_enabled+1)
	or a
	jr nz, .have_raster
	ld a, (__gx4000_raster_enabled+2)
	or a
	jr nz, .have_raster
	ld a, (__gx4000_raster_enabled+3)
	or a
	jr nz, .have_raster
	call __gx4000_wait_vsync_start
	call __gx4000_wait_vsync_end
	ld a, (__gx4000_split_enabled)
	or a
	jr z, .apply_normal_scroll_state
	ld a, (__gx4000_scroll_enabled)
	or a
	jr z, .after_wait
.apply_normal_scroll_state:
	call __gx4000_apply_scroll_state
	jr .after_wait

.have_raster:
	call __gx4000_raster_apply

.after_wait:
	call cpc_music_tick

	pop af
	pop bc
	ret

cpc_vblank_wait:
	jp __gx4000_vblank_wait

	IFNDEF __GX4000_DISABLE_DEFAULT_STAGE_SPRITES
	; Cycle sprite 0 through demo_sheet_frame_000..003.
	; Uses bits 4..3 of a frame counter (changes every 8 vblanks).
__gx4000_anim_step:
	push af
	push bc
	push de
	push hl

	ld a, (__gx4000_anim_counter)
	inc a
	ld (__gx4000_anim_counter), a
	srl a
	srl a
	srl a
	and 0x03
	add a, a
	ld e, a
	ld d, 0
	ld hl, __gx4000_demo_frame_ptrs
	add hl, de
	ld e, (hl)
	inc hl
	ld d, (hl)
	ex de, hl                    ; HL = selected frame source pointer

	call __gx4000_unlock_asic
	call __gx4000_pagein_asic
	ld de, $4000                 ; sprite 0 pixel RAM
	ld bc, $0100                 ; 16x16 = 256 bytes
	ldir
	call __gx4000_pageout_asic

	pop hl
	pop de
	pop bc
	pop af
	ret
	ENDIF

; Apply the currently configured raster program, if any.
__gx4000_raster_apply:
	push af
	push bc
	push de
	push hl

	ld bc, 0
	ld a, (__gx4000_raster_enabled)
	or a
	jp nz, .have_slot
	inc c
	ld a, (__gx4000_raster_enabled+1)
	or a
	jp nz, .have_slot
	inc c
	ld a, (__gx4000_raster_enabled+2)
	or a
	jp nz, .have_slot
	inc c
	ld a, (__gx4000_raster_enabled+3)
	or a
	jp z, .done

.have_slot:
	push bc
	ld b, 0
	ld hl, __gx4000_raster_start_line
	add hl, bc
	ld a, (hl)
	call __gx4000_pagein_asic
	ld ($6800), a
	call __gx4000_pageout_asic
	pop bc
	halt
	defs 16

	push bc
	ld bc, $7FB8
	out (c), c
	pop bc

	ld b, 0
	ld hl, __gx4000_raster_pen
	add hl, bc
	ld a, (hl)
	and $0F
	add a, a
	ld e, a
	ld d, $64
	push de

	ld b, 0
	ld hl, __gx4000_raster_count
	add hl, bc
	ld a, (hl)
	ld b, a

	ld a, c
	add a, a
	ld l, a
	ld h, 0
	ld de, __gx4000_raster_colors_ptr
	add hl, de
	ld e, (hl)
	inc hl
	ld d, (hl)
	ex de, hl
	pop de

	ld a, b
	or a
	jr z, .pageout

.loop:
	ld a, (hl)
	ld (de), a
	inc hl
	inc e
	ld a, (hl)
	ld (de), a
	inc hl
	dec e
	defs 64-2-2-2-1-2-2-2-1-1-3
	dec b
	jp nz, .loop

	jr .pageout

.pageout:
	ld bc, $7FA0
	out (c), c
	call __gx4000_wait_vsync_start
	call __gx4000_wait_vsync_end

.done:
	pop hl
	pop de
	pop bc
	pop af
	ret

	IFNDEF __GX4000_DISABLE_DEFAULT_STAGE_SPRITES
__gx4000_demo_frame_ptrs:
	dw demo_sheet_frame_000
	dw demo_sheet_frame_001
	dw demo_sheet_frame_002
	dw demo_sheet_frame_003
	ENDIF

; Unlock sequence required before accessing ASIC registers/memory.
__gx4000_unlock_asic:
	push af
	push bc
	push de
	push hl
	ld a, (__gx4000_asic_unlocked)
	or a
	jr nz, .done
	di
	ld b, $BC
	ld hl, __gx4000_unlock_sequence
	ld e, 17
.unlock_loop:
	ld a, (hl)
	out (c), a
	inc hl
	dec e
	jr nz, .unlock_loop
	ld a, 1
	ld (__gx4000_asic_unlocked), a
	ei
	pop hl
	pop de
	pop bc
	pop af
	ret
.done:
	pop hl
	pop de
	pop bc
	pop af
	ret

; Page-in ASIC register window at &4000-&7FFF
__gx4000_pagein_asic:
	ld bc, $7FB8
	out (c), c
	ret

; Page-out ASIC register window
__gx4000_pageout_asic:
	ld bc, $7FA0
	out (c), c
	ret

	IFNDEF __GX4000_DISABLE_DEFAULT_STAGE_SPRITES
	; Initialize ASIC sprite RAM/palette and sprite 0 defaults.
	; Mirrors the sequence from known-good CPC+ examples in docs.
__gx4000_sprite_hw_init:
	push af
	push bc
	push de
	push hl

	call __gx4000_unlock_asic
	call __gx4000_pagein_asic

	; Sprite 0 pixel data at ASIC RAM $4000..$40FF.
	ld hl, __gx4000_sprite0_pixels
	ld de, $4000
	ld bc, $0100
	ldir

	; 15-entry sprite palette at ASIC registers $6422..$643F.
	ld hl, __gx4000_sprite_palette
	ld de, $6422
	ld bc, 15*2
	ldir

	; Sprite 0 position and magnification.
	ld hl, 100
	ld ($6000), hl
	ld hl, 100
	ld ($6002), hl
	xor a
	ld ($6004), a

	call __gx4000_pageout_asic

	pop hl
	pop de
	pop bc
	pop af
	ret
	ENDIF

; A = sprite_id (0..15), returns HL = ASIC register base (&6000 + id*8)
__gx4000_sprite_reg_ptr:
	and 0x0F
	add a, a
	add a, a
	add a, a
	ld e, a
	ld d, 0
	ld hl, $6000
	add hl, de
	ret

; A = sprite_id (0..15), returns HL = cached sprite state base.
__gx4000_sprite_state_ptr:
	and 0x0F
	ld l, a
	ld h, 0
	add hl, hl
	add hl, hl
	add hl, hl
	ld de, __gx4000_sprite_state
	add hl, de
	ret

; =============================================================================
; cpc_input_poll(void)
; Poll joystick state and update runtime input byte.
; Source priority for emulator compatibility:
; 1) Combine PSG register $0E matrix read with direct GX4000 pad read on port $80
; 2) Fall back to Kempston-style read at $F600 (active-high on some emulators)
; Stored state is normalized active-high: bit=1 means pressed.
; =============================================================================
cpc_input_poll:
	push af
	push bc
	push de

	; Primary source: CPC/CPC+ joystick 0 on keyboard matrix line 9.
	; Sequence follows CPC+ requirements (inactive phase included).
	call __gx4000_read_joy0_matrix
	ld d, a

	; Fallback #1: direct pad read on port $80 (active-low -> active-high).
	ld bc, $0080
	in a, (c)
	cpl
	and $7F
	ld e, a

	; Fallback #2: Kempston-style raw read at $F600 (active-high).
	ld bc, $F600
	in a, (c)
	and $7F
	ld b, a

	; Use strict source fallback order. Combining the matrix and direct-port
	; reads can assert phantom direction bits on real hardware.
	ld a, d
	or a
	jr nz, .store
	ld a, e
	or a
	jr nz, .store

	; Else keep the Kempston candidate in B and store it.
	ld a, b

.store:
	ld d, a
	ld hl, __gx4000_input_state
	ld a, (hl)
	ld (__gx4000_prev_input_state), a
	ld a, d
	ld (hl), a

	pop de
	pop bc
	pop af
	ret

; Read joystick 0 from keyboard matrix line 9 via PSG register 14.
; Returns A normalized active-high bits:
; bit0=up, bit1=down, bit2=left, bit3=right, bit4=button1, bit5=button2
__gx4000_read_joy0_matrix:
	push bc

	; Port A output mode (needed to select PSG register index).
	ld bc, $F782
	out (c), c

	; Select PSG register 14 (I/O port A).
	ld bc, $F400
	ld a, $0E
	out (c), a
	ld bc, $F6C0
	out (c), c
	ld bc, $F600
	out (c), c

	; Port A input mode, then choose matrix line 9 on port C.
	ld bc, $F792
	out (c), c
	ld bc, $F609
	out (c), c

	; Read selected PSG register data.
	ld bc, $F649
	out (c), c
	ld bc, $F400
	in a, (c)

	; Restore idle PSG and Port A output mode.
	ld bc, $F600
	out (c), c
	ld bc, $F782
	out (c), c

	; Matrix data is active-low; invert and keep joystick bits.
	cpl
	and $3F

	pop bc
	ret

; =============================================================================
; cpc_input_up(uint8_t player)
; Argument: __cpc_input_up_arg_0 = player
; Returns: HL = button state
; =============================================================================
cpc_input_up:
	ld hl, __gx4000_input_state
	ld a, (hl)
	and 0x01                    ; Bit 0 = up
	ld l, a
	ld h, 0
	ret

cpc_input_up_pressed:
	ld a, (__gx4000_input_state)
	and $01
	ld b, a
	ld a, (__gx4000_prev_input_state)
	and $01
	xor $01
	and b
	jr z, .not_pressed
	ld hl, 1
	ret
.not_pressed:
	ld hl, 0
	ret

cpc_input_down:
	ld hl, __gx4000_input_state
	ld a, (hl)
	and 0x02
	srl a
	and 0x01
	ld l, a
	ld h, 0
	ret

cpc_input_down_pressed:
	ld a, (__gx4000_input_state)
	and $02
	ld b, a
	ld a, (__gx4000_prev_input_state)
	and $02
	xor $02
	and b
	jr z, .not_pressed
	ld hl, 1
	ret
.not_pressed:
	ld hl, 0
	ret

cpc_input_left:
	ld hl, __gx4000_input_state
	ld a, (hl)
	and 0x04
	srl a
	srl a
	and 0x01                    ; Bit 2 = left
	ld l, a
	ld h, 0
	ret

cpc_input_left_pressed:
	ld a, (__gx4000_input_state)
	and $04
	ld b, a
	ld a, (__gx4000_prev_input_state)
	and $04
	xor $04
	and b
	jr z, .not_pressed
	ld hl, 1
	ret
.not_pressed:
	ld hl, 0
	ret

cpc_input_right:
	ld hl, __gx4000_input_state
	ld a, (hl)
	and 0x08
	srl a
	srl a
	srl a
	and 0x01                    ; Bit 3 = right
	ld l, a
	ld h, 0
	ret

cpc_input_right_pressed:
	ld a, (__gx4000_input_state)
	and $08
	ld b, a
	ld a, (__gx4000_prev_input_state)
	and $08
	xor $08
	and b
	jr z, .not_pressed
	ld hl, 1
	ret
.not_pressed:
	ld hl, 0
	ret

cpc_input_button1:
	ld hl, __gx4000_input_state
	ld a, (hl)
	and 0x10
	srl a
	srl a
	srl a
	srl a
	and 0x01                    ; Bit 4 = button1
	ld l, a
	ld h, 0
	ret

cpc_input_button1_pressed:
	ld a, (__gx4000_input_state)
	and $10
	ld b, a
	ld a, (__gx4000_prev_input_state)
	and $10
	xor $10
	and b
	jr z, .not_pressed
	ld hl, 1
	ret
.not_pressed:
	ld hl, 0
	ret

cpc_input_button2:
	ld hl, __gx4000_input_state
	ld a, (hl)
	and 0x20                    ; Bit 5 = button2
	srl a
	srl a
	srl a
	srl a
	srl a
	ld l, a
	ld h, 0
	ret

cpc_input_button2_pressed:
	ld a, (__gx4000_input_state)
	and $20
	ld b, a
	ld a, (__gx4000_prev_input_state)
	and $20
	xor $20
	and b
	jr z, .not_pressed
	ld hl, 1
	ret
.not_pressed:
	ld hl, 0
	ret

cpc_input_start:
	ld hl, __gx4000_input_state
	ld a, (hl)
	and 0x40                    ; Bit 6 = start
	srl a
	srl a
	srl a
	srl a
	srl a
	srl a
	ld l, a
	ld h, 0
	ret

cpc_input_start_pressed:
	ld a, (__gx4000_input_state)
	and $40
	ld b, a
	ld a, (__gx4000_prev_input_state)
	and $40
	xor $40
	and b
	jr z, .not_pressed
	ld hl, 1
	ret
.not_pressed:
	ld hl, 0
	ret

; =============================================================================
; cpc_sprite_show(uint8_t sprite_id, uint8_t visible)
; Arguments: __cpc_sprite_show_arg_0 = sprite_id, __cpc_sprite_show_arg_1 = visible
; =============================================================================
__gx4000_bank_select_a:
	ld (__gx4000_current_bank), a
	add a, $80
	ld b, $DF
	ld c, a
	out (c), c
	call __gx4000_cart_window_enable
	ret

; Select one logical RAM bank into the swappable &4000-&7FFF window.
; Logical bank ids 0..8 map to CPC configs C0, C4-C7, CC-CF.
__gx4000_ram_bank_select_a:
	cp 9
	jr c, .bank_ok
	xor a
.bank_ok:
	push hl
	push de
	call __gx4000_pageout_asic
	ld hl, __gx4000_ram_bank_config_table
	ld e, a
	ld d, 0
	add hl, de
	ld a, (hl)
	ld b, $7F
	ld c, a
	out (c), c
	pop de
	pop hl
	ret

cpc_ram_bank_select:
	push af
	push bc
	push hl

	ld hl, (__cpc_ram_bank_select_arg_0)
	ld a, l
	call __gx4000_ram_bank_select_a

	pop hl
	pop bc
	pop af
	ret

__gx4000_ram_bank_reset:
	call __gx4000_pageout_asic
	ld bc, $7FC0
	out (c), c
	ret

cpc_ram_bank_reset:
	jp __gx4000_ram_bank_reset

cpc_bank_select:
	push af
	push bc
	push hl

	; On GX4000/CPC+ cartridges, DFxx selects the cartridge page number and the
	; gate-array ROM/mode write then exposes that selected page in the banked
	; C000-FFFF window used by the current runtime.
	ld hl, (__cpc_bank_select_arg_0)
	ld a, l
	call __gx4000_bank_select_a

	pop hl
	pop bc
	pop af
	ret

; =============================================================================
; cpc_bank_disable()
; =============================================================================
__gx4000_bank_disable:
	xor a
	ld (__gx4000_current_bank), a
	jp __gx4000_rom_mapping_disable

cpc_bank_disable:
	jp __gx4000_bank_disable

; =============================================================================
; cpc_sprite_show(uint8_t sprite_id, uint8_t visible)
; Arguments: __cpc_sprite_show_arg_0 = sprite_id, __cpc_sprite_show_arg_1 = visible
; =============================================================================
__gx4000_sprite_show_ae:
	push af
	push de
	push hl
	ld b, e

	call __gx4000_sprite_state_ptr
	ld a, b
	and 0x01
	ld b, a
	ld (hl), a
	pop hl
	pop de
	pop af
	and 0x0F
	call __gx4000_sprite_reg_ptr
	push bc
	push hl
	call __gx4000_unlock_asic
	call __gx4000_pagein_asic
	pop hl
	pop bc
	inc hl
	inc hl
	inc hl
	inc hl
	ld a, b
	or a
	jr z, .hide
	ld a, %0101
	jr .write_mag
.hide:
	xor a
.write_mag:
	ld (hl), a
	call __gx4000_pageout_asic
	ret

cpc_sprite_show:
	push af
	push bc
	push de
	push hl

	ld hl, (__cpc_sprite_show_arg_0)
	ld a, l
	ld hl, (__cpc_sprite_show_arg_1)
	ld e, l
	call __gx4000_sprite_show_ae

	pop hl
	pop de
	pop bc
	pop af
	ret

; =============================================================================
; cpc_sprite_move(uint8_t sprite_id, uint16_t x, uint16_t y)
; Arguments: __cpc_sprite_move_arg_0 = sprite_id,
;            __cpc_sprite_move_arg_1 = x,
;            __cpc_sprite_move_arg_2 = y
; =============================================================================
__gx4000_sprite_move_abcde:
	push af
	push bc
	push de

	call __gx4000_sprite_state_ptr
	pop de
	pop bc
	inc hl
	inc hl
	ld (hl), c
	inc hl
	ld (hl), b
	inc hl
	ld (hl), e
	inc hl
	ld (hl), d
	pop af
	push bc
	push de
	and 0x0F
	call __gx4000_sprite_reg_ptr
	push hl
	call __gx4000_unlock_asic
	call __gx4000_pagein_asic
	pop hl
	pop de
	pop bc
	ld (hl), c
	inc hl
	ld (hl), b
	inc hl
	ld (hl), e
	inc hl
	ld (hl), d
	call __gx4000_pageout_asic
	ret

cpc_sprite_move:
	push af
	push bc
	push de
	push hl

	ld hl, (__cpc_sprite_move_arg_0)
	ld a, l
	ld bc, (__cpc_sprite_move_arg_1)
	ld de, (__cpc_sprite_move_arg_2)
	call __gx4000_sprite_move_abcde

	pop hl
	pop de
	pop bc
	pop af
	ret

; =============================================================================
; cpc_sprite_collides(uint8_t sprite_a, uint8_t sprite_b, uint16_t tolerance)
; Arguments: __cpc_sprite_collides_arg_0 = sprite_a,
;            __cpc_sprite_collides_arg_1 = sprite_b,
;            __cpc_sprite_collides_arg_2 = tolerance
; =============================================================================
__gx4000_sprite_collides_aehl:
	push bc
	push de
	ld bc, 16
	add hl, bc
	ld (__gx4000_sprite_collision_threshold), hl
	ld c, e
	call __gx4000_sprite_state_ptr
	ld a, (hl)
	or a
	jr z, .collision_false
	inc hl
	inc hl
	ld e, (hl)
	inc hl
	ld d, (hl)
	ld (__gx4000_sprite_collision_x_a), de
	inc hl
	ld e, (hl)
	inc hl
	ld d, (hl)
	ld (__gx4000_sprite_collision_y_a), de

	ld a, c
	call __gx4000_sprite_state_ptr
	ld a, (hl)
	or a
	jr z, .collision_false
	inc hl
	inc hl
	ld e, (hl)
	inc hl
	ld d, (hl)
	ld (__gx4000_sprite_collision_x_b), de
	inc hl
	ld e, (hl)
	inc hl
	ld d, (hl)
	ld (__gx4000_sprite_collision_y_b), de

	ld hl, (__gx4000_sprite_collision_x_a)
	ld de, (__gx4000_sprite_collision_x_b)
	or a
	sbc hl, de
	jr nc, .x_abs_done
	ld h, d
	ld l, e
	ld de, (__gx4000_sprite_collision_x_a)
	or a
	sbc hl, de
.x_abs_done:
	ld de, (__gx4000_sprite_collision_threshold)
	or a
	sbc hl, de
	jr nc, .collision_false

	ld hl, (__gx4000_sprite_collision_y_a)
	ld de, (__gx4000_sprite_collision_y_b)
	or a
	sbc hl, de
	jr nc, .y_abs_done
	ld h, d
	ld l, e
	ld de, (__gx4000_sprite_collision_y_a)
	or a
	sbc hl, de
.y_abs_done:
	ld de, (__gx4000_sprite_collision_threshold)
	or a
	sbc hl, de
	jr nc, .collision_false
	pop de
	pop bc
	ld hl, 1
	ret

.collision_false:
	pop de
	pop bc
	ld hl, 0
	ret

cpc_sprite_collides:
	push af
	push bc
	push de

	ld hl, (__cpc_sprite_collides_arg_0)
	ld a, l
	ld hl, (__cpc_sprite_collides_arg_1)
	ld e, l
	ld hl, (__cpc_sprite_collides_arg_2)
	call __gx4000_sprite_collides_aehl

	pop de
	pop bc
	pop af
	ret
; =============================================================================
; cpc_asic_unlock(void)
; Manually unlock ASIC features for direct register access
; =============================================================================
__gx4000_asic_unlock:
	call __gx4000_unlock_asic
	call __gx4000_pagein_asic
	ret

cpc_asic_unlock:
	push af
	push bc
	push de
	push hl

	call __gx4000_asic_unlock

	pop hl
	pop de
	pop bc
	pop af
	ret

; =============================================================================
; cpc_asic_lock(void)
; Page out ASIC register window and return to normal RAM
; =============================================================================
__gx4000_asic_lock:
	jp __gx4000_pageout_asic

cpc_asic_lock:
	push af
	push bc
	push de
	push hl

	call __gx4000_asic_lock

	pop hl
	pop de
	pop bc
	pop af
	ret

; =============================================================================
; cpc_sound_tone(uint8_t channel, uint16_t period, uint8_t volume)
; Arguments: __cpc_sound_tone_arg_0 = channel,
;            __cpc_sound_tone_arg_1 = period,
;            __cpc_sound_tone_arg_2 = volume
; =============================================================================
cpc_sound_tone:
	push hl
	push bc
	push de
	push af
	
	; Channel in A (0..2), period in DE, volume in L
	ld hl, (__cpc_sound_tone_arg_0)
	ld a, l
	and 0x03
	ld b, a

	ld de, (__cpc_sound_tone_arg_1)
	ld hl, (__cpc_sound_tone_arg_2)
	ld a, l
	and 0x0F
	ld l, a

	; reg = channel*2, write tone fine (E) and coarse (D&0x0F)
	ld a, b
	add a, a
	ld c, a
	ld a, c
	ld e, e
	call __gx4000_psg_write

	ld a, c
	inc a
	ld c, a
	ld a, d
	and 0x0F
	ld e, a
	ld a, c
	call __gx4000_psg_write

	; Volume register = 8 + channel
	ld a, b
	add a, 8
	ld e, l
	call __gx4000_psg_write

	; Enable tone on this channel in mixer shadow (clear bit channel)
	ld a, (__gx4000_psg_mixer)
	ld c, a
	ld a, b
	and 0x03
	jr z, .mix_ch0
	dec a
	jr z, .mix_ch1
	res 2, c
	jr .mix_write
.mix_ch0:
	res 0, c
	jr .mix_write
.mix_ch1:
	res 1, c
.mix_write:
	ld a, c
	ld (__gx4000_psg_mixer), a
	ld e, a
	ld a, 7
	call __gx4000_psg_write

	; No border debug writes here; keep hardware state deterministic.
	
	pop af
	pop de
	pop bc
	pop hl
	ret

; =============================================================================
; cpc_sound_silence(uint8_t channel)
; Arguments: __cpc_sound_silence_arg_0 = channel
; =============================================================================
cpc_sound_silence:
	push hl
	push bc
	push de
	
	; channel in B
	ld hl, (__cpc_sound_silence_arg_0)
	ld a, l
	and 0x03
	ld b, a

	; Set volume register to zero for the channel
	ld a, b
	add a, 8
	ld e, 0
	call __gx4000_psg_write

	; Disable tone bit in mixer shadow (set bit channel)
	ld a, (__gx4000_psg_mixer)
	ld c, a
	ld a, b
	and 0x03
	jr z, .sil_ch0
	dec a
	jr z, .sil_ch1
	set 2, c
	jr .sil_mix_write
.sil_ch0:
	set 0, c
	jr .sil_mix_write
.sil_ch1:
	set 1, c
.sil_mix_write:
	ld a, c
	ld (__gx4000_psg_mixer), a
	ld e, a
	ld a, 7
	call __gx4000_psg_write

	; No border debug writes here; silence only affects PSG.
	
	pop de
	pop bc
	pop hl
	ret

; =============================================================================
; cpc_music_play(const uint16_t* periods, const uint8_t* volumes, uint8_t steps)
; Arguments: __cpc_music_play_arg_0 = periods, __cpc_music_play_arg_1 = volumes,
;            __cpc_music_play_arg_2 = steps
; =============================================================================
cpc_music_play:
	push af
	push bc
	push de
	push hl

	ld hl, (__cpc_music_play_arg_0)
	ld (__gx4000_music_periods_ptr), hl
	ld hl, (__cpc_music_play_arg_1)
	ld (__gx4000_music_volumes_ptr), hl
	ld hl, (__cpc_music_play_arg_2)
	ld a, l
	ld (__gx4000_music_steps), a
	xor a
	ld (__gx4000_music_index), a
	ld (__gx4000_music_counter), a
	ld (__gx4000_music_paused), a

	pop hl
	pop de
	pop bc
	pop af
	ret

; =============================================================================
; cpc_music_stop(void)
; =============================================================================
cpc_music_stop:
	push af
	push bc
	push de
	push hl
	xor a
	ld (__gx4000_music_paused), a
	inc a
	ld (__gx4000_music_paused), a
	xor a
	ld (__gx4000_music_counter), a
	ld (__gx4000_music_index), a
	ld hl, 0
	ld (__cpc_sound_silence_arg_0), hl
	call cpc_sound_silence
	pop hl
	pop de
	pop bc
	pop af
	ret

; =============================================================================
; cpc_music_toggle(void)
; =============================================================================
cpc_music_toggle:
	push af
	ld a, (__gx4000_music_steps)
	or a
	jr z, .done
	ld hl, (__gx4000_music_periods_ptr)
	ld a, h
	or l
	jr z, .done
	ld hl, (__gx4000_music_volumes_ptr)
	ld a, h
	or l
	jr z, .done
	ld a, (__gx4000_music_paused)
	or a
	jr z, .pause
	xor a
	ld (__gx4000_music_paused), a
	ld (__gx4000_music_counter), a
	ld (__gx4000_music_index), a
	jr .done
.pause:
	call cpc_music_stop
.done:
	pop af
	ret

; =============================================================================
; cpc_music_tick(void)
; =============================================================================
cpc_music_tick:
	push af
	push bc
	push de
	push hl

	ld a, (__gx4000_music_steps)
	or a
	jp z, .done
	ld a, (__gx4000_music_paused)
	or a
	jp nz, .done
	ld hl, (__gx4000_music_periods_ptr)
	ld a, h
	or l
	jp z, .done
	ld hl, (__gx4000_music_volumes_ptr)
	ld a, h
	or l
	jp z, .done

	ld a, (__gx4000_music_counter)
	or a
	jr z, .advance
	dec a
	ld (__gx4000_music_counter), a
	jr .done

.advance:
	ld a, (__gx4000_music_index)
	ld b, a
	ld a, (__gx4000_music_steps)
	cp b
	jr nz, .index_ok
	xor a
	ld (__gx4000_music_index), a
	ld b, a

.index_ok:
	ld e, b
	ld d, 0
	ld hl, (__gx4000_music_periods_ptr)
	add hl, de
	add hl, de
	ld e, (hl)
	inc hl
	ld d, (hl)

	ld hl, (__gx4000_music_volumes_ptr)
	ld a, b
	ld e, a
	ld d, 0
	add hl, de
	ld a, (hl)
	and $0F
	ld c, a

	ld a, d
	or e
	jr z, .silence
	ld a, c
	or a
	jr z, .silence

	ld hl, 0
	ld (__cpc_sound_tone_arg_0), hl
	ld hl, de
	ld (__cpc_sound_tone_arg_1), hl
	ld l, c
	ld h, 0
	ld (__cpc_sound_tone_arg_2), hl
	call cpc_sound_tone
	jr .post_step

.silence:
	ld hl, 0
	ld (__cpc_sound_silence_arg_0), hl
	call cpc_sound_silence

.post_step:
	ld a, (__gx4000_music_tempo)
	or a
	jr nz, .store_counter
	ld a, 1
.store_counter:
	dec a
	ld (__gx4000_music_counter), a
	ld a, (__gx4000_music_index)
	inc a
	ld (__gx4000_music_index), a

.done:
	pop hl
	pop de
	pop bc
	pop af
	ret

; =============================================================================
; cpc_font_select(uint8_t font_id)
; Arguments: __cpc_font_select_arg_0 = font id
; =============================================================================
cpc_font_select:
	push hl
	ld hl, (__cpc_font_select_arg_0)
	ld a, l
	ld (__gx4000_font_id), a
	pop hl
	ret

; =============================================================================
; cpc_text_set_ink(uint8_t ink)
; Arguments: __cpc_text_set_ink_arg_0 = firmware ink id
; =============================================================================
cpc_text_set_ink:
	push hl
	ld hl, (__cpc_text_set_ink_arg_0)
	ld a, l
	ld (__gx4000_text_glyph_ink), a
	pop hl
	ret

; =============================================================================
; cpc_text_set_paper(uint8_t ink)
; Arguments: __cpc_text_set_paper_arg_0 = firmware ink id
; =============================================================================
cpc_text_set_paper:
	push hl
	ld hl, (__cpc_text_set_paper_arg_0)
	ld a, l
	ld (__gx4000_text_paper_ink), a
	pop hl
	ret

; =============================================================================
; cpc_text_set_cursor(uint8_t col, uint8_t row)
; Arguments: __cpc_text_set_cursor_arg_0 = col, __cpc_text_set_cursor_arg_1 = row
; =============================================================================
cpc_text_set_cursor:
	push hl
	ld hl, (__cpc_text_set_cursor_arg_0)
	ld a, l
	ld (__gx4000_text_cursor_x), a
	ld (__gx4000_text_origin_x), a
	ld hl, (__cpc_text_set_cursor_arg_1)
	ld a, l
	ld (__gx4000_text_cursor_y), a
	ld (__gx4000_text_origin_y), a
	pop hl
	ret

; =============================================================================
; cpc_text_get_char_width(void)
; Returns current font character width in pixels (HL low byte).
; =============================================================================
cpc_text_get_char_width:
	ld a, __gx4000_font_char_width
	ld l, a
	ld h, 0
	ret

; =============================================================================
; cpc_text_get_char_height(void)
; Returns current font character height in pixels (HL low byte).
; =============================================================================
cpc_text_get_char_height:
	ld a, __gx4000_font_char_height
	ld l, a
	ld h, 0
	ret

; =============================================================================
; cpc_text_get_row_advance(void)
; Returns text row advance in scanlines. Matches renderer behavior.
; =============================================================================
cpc_text_get_row_advance:
	ld a, __gx4000_font_char_height
	cp 8
	jr nc, .have_advance
	ld a, 8
.have_advance:
	ld l, a
	ld h, 0
	ret

; =============================================================================
; cpc_text_print_at_px(uint16_t x_px, uint16_t y_px, const char* text)
; Converts pixel coordinates to text cell coordinates using current font metrics,
; then delegates to cpc_text_print_at.
; =============================================================================
cpc_text_print_at_px:
	push af
	push bc
	push de
	push hl

	; col = x_px / char_width
	ld hl, (__cpc_text_print_at_px_arg_0)
	ld a, l
	ld c, __gx4000_font_char_width
	ld b, 0
.div_x_loop:
	cp c
	jr c, .div_x_done
	sub c
	inc b
	jr .div_x_loop
.div_x_done:
	ld l, b
	ld h, 0
	ld (__cpc_text_print_at_arg_0), hl

	; row = y_px / row_advance
	ld hl, (__cpc_text_print_at_px_arg_1)
	ld a, l
	ld c, __gx4000_font_char_height
	cp 8
	jr nc, .have_row_divisor
	ld c, 8
.have_row_divisor:
	ld b, 0
.div_y_loop:
	cp c
	jr c, .div_y_done
	sub c
	inc b
	jr .div_y_loop
.div_y_done:
	ld l, b
	ld h, 0
	ld (__cpc_text_print_at_arg_1), hl

	ld hl, (__cpc_text_print_at_px_arg_2)
	ld (__cpc_text_print_at_arg_2), hl
	call cpc_text_print_at

	pop hl
	pop de
	pop bc
	pop af
	ret

; =============================================================================
; cpc_text_clear(void)
; Clears the 32-byte text scratch line and resets cursor.
; =============================================================================
cpc_text_clear:
	push af
	push bc
	push hl

	ld hl, __gx4000_text_scratch
	xor a
	ld b, 32
.clear_loop:
	ld (hl), a
	inc hl
	djnz .clear_loop

	xor a
	ld (__gx4000_text_cursor_x), a
	ld (__gx4000_text_cursor_y), a
	ld (__gx4000_text_origin_x), a
	ld (__gx4000_text_origin_y), a

	pop hl
	pop bc
	pop af
	ret

; =============================================================================
; cpc_text_putc(uint8_t ch)
; Writes into a scratch line buffer (render integration comes in a later phase).
; Arguments: __cpc_text_putc_arg_0 = character
; =============================================================================
cpc_text_putc:
	push af
	push bc
	push de
	push hl

	ld hl, (__cpc_text_putc_arg_0)
	ld c, l

	ld a, (__gx4000_text_cursor_x)
	cp 32
	jr c, .x_ok
	xor a
	ld (__gx4000_text_cursor_x), a
.x_ok:
	ld e, a
	ld d, 0
	ld hl, __gx4000_text_scratch
	add hl, de
	ld a, c
	ld (hl), a

	ld a, (__gx4000_text_cursor_x)
	inc a
	cp 32
	jr c, .store_x
	xor a
.store_x:
	ld (__gx4000_text_cursor_x), a

	pop hl
	pop de
	pop bc
	pop af
	ret

; =============================================================================
; cpc_text_print(const char* text)
; Writes zero-terminated text into the scratch line buffer.
; Arguments: __cpc_text_print_arg_0 = pointer to text
; =============================================================================
cpc_text_print:
	push af
	push bc
	push de
	push hl

	ld hl, (__cpc_text_print_arg_0)
.print_loop:
	ld a, (hl)
	or a
	jp z, .print_done

	ld de, __cpc_text_putc_arg_0
	ld (de), a
	inc de
	xor a
	ld (de), a
	call cpc_text_putc

	inc hl
	jp .print_loop

.print_done:
	pop hl
	pop de
	pop bc
	pop af
	ret

; =============================================================================
; cpc_text_print_at(uint8_t col, uint8_t row, const char* text)
; High-level helper that starts a fresh scratch line when the target row
; changes or the caller writes from the current/earlier origin column,
; then positions the cursor, writes the text, and renders it.
; Arguments:
;   __cpc_text_print_at_arg_0 = column in character cells
;   __cpc_text_print_at_arg_1 = row in character cells
;   __cpc_text_print_at_arg_2 = pointer to null-terminated text
; =============================================================================
cpc_text_print_at:
	push af
	push bc
	push hl

	ld hl, (__cpc_text_print_at_arg_1)
	ld a, (__gx4000_text_origin_y)
	cp l
	jr nz, .clear_line

	ld hl, (__cpc_text_print_at_arg_0)
	ld b, l
	ld a, (__gx4000_text_origin_x)
	cp b
	jr nc, .clear_line
	jr .line_ready

.clear_line:
	call cpc_text_clear

.line_ready:

	ld hl, (__cpc_text_print_at_arg_0)
	ld (__cpc_text_set_cursor_arg_0), hl
	ld hl, (__cpc_text_print_at_arg_1)
	ld (__cpc_text_set_cursor_arg_1), hl
	call cpc_text_set_cursor

	ld hl, (__cpc_text_print_at_arg_2)
	ld (__cpc_text_print_arg_0), hl
	call cpc_text_print

	ld hl, 0
	ld (__cpc_text_render_custom_arg_0), hl
	ld hl, 0
	ld (__cpc_text_render_custom_arg_1), hl
	ld hl, 0
	ld (__cpc_text_render_custom_arg_2), hl
	ld hl, $C000
	ld (__cpc_text_render_custom_arg_3), hl
	call cpc_text_render_custom

	pop hl
	pop bc
	pop af
	ret

; =============================================================================
; cpc_text_render_custom(const uint16_t* glyph_ptrs, uint8_t char_width, uint8_t char_height, uint16_t screen_addr)
; Renders the text scratch line to screen using font glyphs.
; Arguments:
;   __cpc_text_render_custom_arg_0 = glyph pointers table (16-bit word array)
;   __cpc_text_render_custom_arg_1 = char width in pixels (typically 4)
;   __cpc_text_render_custom_arg_2 = char height in pixels (typically 5)
;   __cpc_text_render_custom_arg_3 = screen base address (typically 0xC000)
; 
; Iterates through 32-char scratch buffer and copies glyph data to screen.
; Glyph data is treated as raw pixel bytes; copies row by row.
; =============================================================================
cpc_text_render_custom:
	push af
	push bc
	push de
	push hl
	push ix

	ld a, (__gx4000_text_cursor_x)
	ld b, a
	ld a, (__gx4000_text_origin_x)
	ld c, a
	ld a, b
	sub c
	jp z, .render_done

	ld hl, (__cpc_text_render_custom_arg_3)
	ld a, h
	or l
	jr nz, .have_screen_base
	ld hl, $C000
.have_screen_base:
	ld (__cpc_text_render_screen_origin), hl

	ld hl, (__cpc_text_render_custom_arg_0)
	ld a, h
	or l
	jr nz, .have_custom_glyph_base
	ld a, __gx4000_runtime_font_source
	ld (__cpc_text_render_font_source), a
	ld hl, __gx4000_font_glyphs
	jr .store_glyph_base
.have_custom_glyph_base:
	ld a, 1
	ld (__cpc_text_render_font_source), a
.store_glyph_base:
	ld (__cpc_text_render_glyph_base), hl
.glyph_base_ready:

	ld a, (__cpc_text_render_custom_arg_1)
	or a
	jr nz, .have_char_width
	ld a, __gx4000_font_char_width
.have_char_width:
	ld c, a
	ld a, c
	inc a
	srl a
.have_source_bytes_per_row:
	ld (__cpc_text_render_source_bytes_per_row), a
	ld a, (__gx4000_screen_mode)
	cp 1
	jr z, .compute_mode1_row_bytes
	cp 2
	jr z, .compute_mode2_row_bytes
	ld a, c
	inc a
	srl a
	jr .have_screen_row_bytes
.compute_mode1_row_bytes:
	ld a, c
	add a, 3
	srl a
	srl a
	jr .have_screen_row_bytes
.compute_mode2_row_bytes:
	ld a, c
	add a, 7
	srl a
	srl a
	srl a
.have_screen_row_bytes:
	ld (__cpc_text_render_bytes_per_row), a

	ld a, (__cpc_text_render_custom_arg_2)
	or a
	jr nz, .have_char_height
	ld a, __gx4000_font_char_height
.have_char_height:
	ld (__cpc_text_render_height), a

	ld hl, (__cpc_text_render_screen_origin)
	ld a, (__gx4000_text_origin_y)
	or a
	jr z, .row_base_ready
	ld b, a
.advance_text_rows:
	push bc
	ld a, (__cpc_text_render_height)
	cp 8
	jr nc, .have_row_advance
	ld a, 8
.have_row_advance:
	ld b, a
.advance_scanlines:
	call __gx4000_text_scr_next_line
	djnz .advance_scanlines
	pop bc
	djnz .advance_text_rows
.row_base_ready:
	ld (__cpc_text_render_screen_origin), hl

	ld a, (__gx4000_text_palette_override_enabled)
	or a
	jr z, .skip_text_palette_override
	; Preserve the startup palette for now. The current CPC+ text palette override
	; must only darken the glyph pens. Keep pen 0 as the startup background and
	; map pens 1..4 to black so the imported font's low pen indices contrast.
	call __gx4000_text_palette_init
.skip_text_palette_override:

	ld ix, __gx4000_text_scratch
	ld a, (__gx4000_text_origin_x)
	ld c, a
	ld a, (__gx4000_text_cursor_x)
	sub c
	ld b, a
	ld (__cpc_text_render_char_count), a
	ld de, 0
.skip_origin_chars:
	ld a, c
	or a
	jr z, .char_loop_start
	inc ix
	ld a, (__cpc_text_render_bytes_per_row)
	add a, e
	ld e, a
	jr nc, .skip_origin_offset_ok
	inc d
.skip_origin_offset_ok:
	dec c
	jr .skip_origin_chars

.char_loop_start:
	ld a, b
	or a
	jp z, .render_done
	ld a, (__gx4000_text_palette_override_enabled)
	or a
	jr z, .skip_clear_area_asset
	call __cpc_text_render_clear_area
.skip_clear_area_asset:

.char_loop_asset:
	ld a, (ix+0)
	cp 32
	jp z, .next_char_asset
	or a
	jp z, .render_done
	call __gx4000_font_map_char
	cp $FF
	jp z, .next_char_asset

	push bc
	push de
	push hl
	push af
	add hl, de
	ld (__cpc_text_render_screen_pos), hl
	pop af
	call __gx4000_font_load_glyph_ptr
	ld (__cpc_text_render_glyph_ptr), hl
	call __gx4000_font_materialize_glyph
	ld a, (__cpc_text_render_height)
	ld (__cpc_text_render_row_idx), a
.glyph_row_loop_asset:
	ld hl, (__cpc_text_render_screen_pos)
	ld de, (__cpc_text_render_glyph_ptr)
	ld a, (__gx4000_screen_mode)
	cp 1
	jr z, .glyph_row_mode1_asset
	cp 2
	jr z, .glyph_row_mode2_asset
	ld a, (__cpc_text_render_source_bytes_per_row)
	ld b, a
.glyph_col_loop_mode0_asset:
	ld a, (de)
	ld c, a
	ld a, (__gx4000_text_palette_override_enabled)
	or a
	ld a, c
	jr nz, .glyph_col_mode0_normal_asset
	call __gx4000_mode0_overlay_pair
	jr .glyph_col_mode0_store_asset
.glyph_col_mode0_normal_asset:
	call __gx4000_mode0_apply_text_style_pair
	call __gx4000_mode0_encode_pair
.glyph_col_mode0_store_asset:
	ld (hl), a
	inc hl
	inc de
	dec b
	jr nz, .glyph_col_loop_mode0_asset
	jr .glyph_row_done_asset
.glyph_row_mode1_asset:
	call __gx4000_mode1_encode_row
	jr .glyph_row_done_asset
.glyph_row_mode2_asset:
	call __gx4000_mode2_encode_row
.glyph_row_done_asset:
	ld (__cpc_text_render_glyph_ptr), de
	ld hl, (__cpc_text_render_screen_pos)
	call __gx4000_text_scr_next_line
	ld (__cpc_text_render_screen_pos), hl
	ld a, (__cpc_text_render_row_idx)
	dec a
	ld (__cpc_text_render_row_idx), a
	jr nz, .glyph_row_loop_asset
		jr .glyph_done_asset


.glyph_done_asset:
	pop hl
	pop de
	pop bc

.next_char_asset:
	inc ix
	ld a, (__cpc_text_render_bytes_per_row)
	add a, e
	ld e, a
	jr nc, .offset_ok_asset
	inc d
.offset_ok_asset:
	dec b
	jp nz, .char_loop_asset
	jp .render_done

.render_done:
	pop ix
	pop hl
	pop de
	pop bc
	pop af
	ret

__gx4000_font_map_char:
	push hl
	push de
	push bc
	ld l, a
	ld h, 0
	ld a, (__cpc_text_render_font_source)
	cp 2
	jr nz, .direct_map
	call __gx4000_font_default_bank_enable
	ld de, __gx4000_font_ascii_map
	add hl, de
	ld a, (hl)
	call __gx4000_font_default_bank_disable
	jr .done
.direct_map:
	ld de, __gx4000_font_ascii_map
	add hl, de
	ld a, (hl)

.done:
	pop bc
	pop de
	pop hl
	ret

__gx4000_font_load_glyph_ptr:
	ld c, a
	ld a, (__cpc_text_render_font_source)
	cp 2
	jr nz, .direct_load
	push de
	ld e, c
	ld d, 0
	ld hl, (__cpc_text_render_glyph_base)
	add hl, de
	add hl, de
	call __gx4000_font_default_bank_enable
	ld e, (hl)
	inc hl
	ld d, (hl)
	call __gx4000_font_default_bank_disable
	ex de, hl
	pop de
	ret
.direct_load:
	push de
	ld e, c
	ld d, 0
	ld hl, (__cpc_text_render_glyph_base)
	add hl, de
	add hl, de
	ld e, (hl)
	inc hl
	ld d, (hl)
	ex de, hl
	pop de
	ret

__gx4000_font_materialize_glyph:
	push af
	push bc
	push de
	push hl
	ld a, (__cpc_text_render_font_source)
	cp 2
	jr nz, .done
	call __gx4000_font_default_bank_enable
	ld hl, (__cpc_text_render_glyph_ptr)
	ld de, __cpc_text_render_glyph_buffer
	ld a, (__cpc_text_render_height)
	ld b, a
.row_loop:
	ld a, (__cpc_text_render_source_bytes_per_row)
	ld c, a
.byte_loop:
	ld a, (hl)
	ld (de), a
	inc hl
	inc de
	dec c
	jr nz, .byte_loop
	djnz .row_loop
	call __gx4000_font_default_bank_disable
	ld hl, __cpc_text_render_glyph_buffer
	ld (__cpc_text_render_glyph_ptr), hl
.done:
	pop hl
	pop de
	pop bc
	pop af
	ret


__gx4000_font_default_bank_enable:
	di
	ld a, (__gx4000_current_bank)
	ld (__gx4000_font_prev_bank), a
	ld hl, __gx4000_runtime_font_bank_id
	ld (__cpc_bank_select_arg_0), hl
	call cpc_bank_select
	ret


__gx4000_font_default_bank_disable:
	ld a, (__gx4000_font_prev_bank)
	or a
	jr z, .disable_to_base
	ld l, a
	ld h, 0
	ld (__cpc_bank_select_arg_0), hl
	call cpc_bank_select
	jr .done
.disable_to_base:
	call cpc_bank_disable
.done:
	ei
	ret

__gx4000_mode0_encode_pair:
	push bc
	ld c, a
	xor a
	bit 4, c
	jr z, .left_bit0_done
	or $80
.left_bit0_done:
	bit 0, c
	jr z, .right_bit0_done
	or $40
.right_bit0_done:
	bit 6, c
	jr z, .left_bit2_done
	or $20
.left_bit2_done:
	bit 2, c
	jr z, .right_bit2_done
	or $10
.right_bit2_done:
	bit 5, c
	jr z, .left_bit1_done
	or $08
.left_bit1_done:
	bit 1, c
	jr z, .right_bit1_done
	or $04
.right_bit1_done:
	bit 7, c
	jr z, .left_bit3_done
	or $02
.left_bit3_done:
	bit 3, c
	jr z, .right_bit3_done
	or $01
.right_bit3_done:
	pop bc
	ret


; A = encoded mode 0 screen byte, returns A = packed CPC nibble pair
;      upper nibble = left pixel pen, lower nibble = right pixel pen
__gx4000_mode0_decode_pair:
	push bc
	ld c, a
	xor a
	bit 7, c
	jr z, .decode_left_bit0_done
	or $10
.decode_left_bit0_done:
	bit 3, c
	jr z, .decode_left_bit1_done
	or $20
.decode_left_bit1_done:
	bit 5, c
	jr z, .decode_left_bit2_done
	or $40
.decode_left_bit2_done:
	bit 1, c
	jr z, .decode_left_bit3_done
	or $80
.decode_left_bit3_done:
	bit 6, c
	jr z, .decode_right_bit0_done
	or $01
.decode_right_bit0_done:
	bit 2, c
	jr z, .decode_right_bit1_done
	or $02
.decode_right_bit1_done:
	bit 4, c
	jr z, .decode_right_bit2_done
	or $04
.decode_right_bit2_done:
	bit 0, c
	jr z, .decode_right_bit3_done
	or $08
.decode_right_bit3_done:
	pop bc
	ret

__gx4000_text_style_map_nibble:
	or a
	ret z
	ld a, 2
	ret

__gx4000_mode0_apply_text_style_pair:
	push bc
	ld c, a
	ld a, (__gx4000_text_style_id)
	or a
	jr z, .done
	ld a, c
	and $F0
	rrca
	rrca
	rrca
	rrca
	call __gx4000_text_style_map_nibble
	rlca
	rlca
	rlca
	rlca
	ld b, a
	ld a, c
	and $0F
	call __gx4000_text_style_map_nibble
	or b
	ld c, a
.done:
	ld a, c
	pop bc
	ret


; Transparent text overlay for mode 0.
; Input:
;   A = packed glyph pair (non-zero nibble means draw pixel)
;   HL = destination screen byte address
; Output:
;   A = encoded mode 0 byte with glyph pixels replaced using current glyph pen.
__gx4000_mode0_overlay_pair:
	push de
	push bc
	ld d, a
	ld a, (hl)
	call __gx4000_mode0_decode_pair
	ld e, a
	ld a, (__gx4000_text_paper_ink)
	and $0F
	ld b, a

	; Left pixel (upper nibble)
	ld a, d
	and $F0
	jr z, .overlay_left_paper
	ld a, (__gx4000_text_glyph_ink)
	and $0F
	jr .overlay_left_apply
.overlay_left_paper:
	ld a, b
.overlay_left_apply:
	add a, a
	add a, a
	add a, a
	add a, a
	ld c, a
	ld a, e
	and $0F
	or c
	ld e, a

	; Right pixel (lower nibble)
	ld a, d
	and $0F
	jr z, .overlay_right_paper
	ld a, (__gx4000_text_glyph_ink)
	and $0F
	jr .overlay_right_apply
.overlay_right_paper:
	ld a, b
.overlay_right_apply:
	ld c, a
	ld a, e
	and $F0
	or c
	ld e, a

	ld a, e
	call __gx4000_mode0_encode_pair
	pop bc
	pop de
	ret


__gx4000_mode1_encode_row:
	push bc
	ld a, (__cpc_text_render_source_bytes_per_row)
	ld b, a
	ld a, (__cpc_text_render_bytes_per_row)
	ld c, a
.mode1_output_loop:
	xor a
	ld (__cpc_text_render_row_bytes), a
	ld a, b
	or a
	jr z, .mode1_skip_left
	ld a, (de)
	inc de
	dec b
	call __gx4000_mode1_encode_pair_left
	ld (__cpc_text_render_row_bytes), a
.mode1_skip_left:
	ld a, b
	or a
	jr z, .mode1_write_byte
	ld a, (de)
	inc de
	dec b
	call __gx4000_mode1_encode_pair_right
	push af
	ld a, (__cpc_text_render_row_bytes)
	pop bc
	or c
	ld (__cpc_text_render_row_bytes), a
.mode1_write_byte:
	ld a, (__cpc_text_render_row_bytes)
	ld (hl), a
	inc hl
	dec c
	jr nz, .mode1_output_loop
	pop bc
	ret

__gx4000_mode1_encode_pair_left:
	push bc
	ld c, a
	xor a
	ld b, c
	ld c, $F0
	and c
	jr z, .mode1_left_pixel0_done
	ld a, $88
.mode1_left_pixel0_done:
	ld c, b
	ld b, a
	ld a, c
	and $0F
	jr z, .mode1_left_pixel1_done
	ld a, b
	or $44
	jr .mode1_left_done
.mode1_left_pixel1_done:
	ld a, b
.mode1_left_done:
	pop bc
	ret

__gx4000_mode1_encode_pair_right:
	push bc
	ld c, a
	xor a
	ld b, c
	ld c, $F0
	and c
	jr z, .mode1_right_pixel0_done
	ld a, $22
.mode1_right_pixel0_done:
	ld c, b
	ld b, a
	ld a, c
	and $0F
	jr z, .mode1_right_pixel1_done
	ld a, b
	or $11
	jr .mode1_right_done
.mode1_right_pixel1_done:
	ld a, b
.mode1_right_done:
	pop bc
	ret

__gx4000_mode2_encode_row:
	push bc
	ld a, (__cpc_text_render_source_bytes_per_row)
	ld b, a
	ld a, (__cpc_text_render_bytes_per_row)
	ld c, a
.mode2_output_loop:
	xor a
	ld (__cpc_text_render_row_bytes), a
	ld a, b
	or a
	jr z, .mode2_skip_pair76
	ld a, (de)
	inc de
	dec b
	call __gx4000_mode2_encode_pair_76
	ld (__cpc_text_render_row_bytes), a
.mode2_skip_pair76:
	ld a, b
	or a
	jr z, .mode2_after_pair54
	ld a, (de)
	inc de
	dec b
	call __gx4000_mode2_encode_pair_54
	push af
	ld a, (__cpc_text_render_row_bytes)
	pop bc
	or c
	ld (__cpc_text_render_row_bytes), a
.mode2_after_pair54:
	ld a, b
	or a
	jr z, .mode2_after_pair32
	ld a, (de)
	inc de
	dec b
	call __gx4000_mode2_encode_pair_32
	push af
	ld a, (__cpc_text_render_row_bytes)
	pop bc
	or c
	ld (__cpc_text_render_row_bytes), a
.mode2_after_pair32:
	ld a, b
	or a
	jr z, .mode2_write_byte
	ld a, (de)
	inc de
	dec b
	call __gx4000_mode2_encode_pair_10
	push af
	ld a, (__cpc_text_render_row_bytes)
	pop bc
	or c
	ld (__cpc_text_render_row_bytes), a
.mode2_write_byte:
	ld a, (__cpc_text_render_row_bytes)
	ld (hl), a
	inc hl
	dec c
	jr nz, .mode2_output_loop
	pop bc
	ret

__gx4000_mode2_encode_pair_76:
	push bc
	ld c, a
	xor a
	ld b, c
	ld c, $F0
	and c
	jr z, .mode2_76_pixel0_done
	ld a, $80
.mode2_76_pixel0_done:
	ld c, b
	ld b, a
	ld a, c
	and $0F
	jr z, .mode2_76_pixel1_done
	ld a, b
	or $40
	jr .mode2_76_done
.mode2_76_pixel1_done:
	ld a, b
.mode2_76_done:
	pop bc
	ret

__gx4000_mode2_encode_pair_54:
	push bc
	ld c, a
	xor a
	ld b, c
	ld c, $F0
	and c
	jr z, .mode2_54_pixel0_done
	ld a, $20
.mode2_54_pixel0_done:
	ld c, b
	ld b, a
	ld a, c
	and $0F
	jr z, .mode2_54_pixel1_done
	ld a, b
	or $10
	jr .mode2_54_done
.mode2_54_pixel1_done:
	ld a, b
.mode2_54_done:
	pop bc
	ret

__gx4000_mode2_encode_pair_32:
	push bc
	ld c, a
	xor a
	ld b, c
	ld c, $F0
	and c
	jr z, .mode2_32_pixel0_done
	ld a, $08
.mode2_32_pixel0_done:
	ld c, b
	ld b, a
	ld a, c
	and $0F
	jr z, .mode2_32_pixel1_done
	ld a, b
	or $04
	jr .mode2_32_done
.mode2_32_pixel1_done:
	ld a, b
.mode2_32_done:
	pop bc
	ret

__gx4000_mode2_encode_pair_10:
	push bc
	ld c, a
	xor a
	ld b, c
	ld c, $F0
	and c
	jr z, .mode2_10_pixel0_done
	ld a, $02
.mode2_10_pixel0_done:
	ld c, b
	ld b, a
	ld a, c
	and $0F
	jr z, .mode2_10_pixel1_done
	ld a, b
	or $01
	jr .mode2_10_done
.mode2_10_pixel1_done:
	ld a, b
.mode2_10_done:
	pop bc
	ret

__gx4000_scr_next_line:
	ld a, h
	add a, 8
	ld h, a
	ld a, h
	and $38
	ret nz

	ld a, l
	add a, $50
	ld l, a
	ld a, h
	adc a, $C0
	ld h, a
	ret

__gx4000_text_scr_next_line:
	ld a, h
	add a, 8
	ld h, a
	ld a, h
	and $38
	ret nz

	ld a, l
	add a, $50
	ld l, a
	ld a, h
	adc a, $C0
	ld h, a
	ret

__cpc_text_render_clear_area:
	push af
	push bc
	push de
	push hl

	ld a, (__cpc_text_render_char_count)
	ld e, a
	xor a
	ld c, a
	ld a, (__cpc_text_render_bytes_per_row)
	ld b, a
.clear_width_mul:
	ld a, e
	or a
	jr z, .clear_width_done
	ld a, c
	add a, b
	ld c, a
	dec e
	jr .clear_width_mul
.clear_width_done:
	ld b, 0
	ld hl, (__cpc_text_render_screen_origin)
	ld a, (__cpc_text_render_height)
	ld d, a
.clear_row:
	push hl
	push de
	ld e, c
	xor a
.clear_byte:
	ld (hl), a
	inc hl
	dec e
	jr nz, .clear_byte
	pop de
	pop hl
	call __gx4000_text_scr_next_line
	dec d
	jr nz, .clear_row

	pop hl
	pop de
	pop bc
	pop af
	ret

__gx4000_text_palette_init:
	push af
	push bc

	ld bc, $7F00
	out (c), c
	ld a, (__gx4000_text_paper_ink)
	call __gx4000_palette_hw_from_firmware
	or $40
	out (c), a

	ld a, (__gx4000_text_glyph_ink)
	call __gx4000_palette_hw_from_firmware
	or $40

	ld bc, $7F01
	out (c), c
	out (c), a

	ld bc, $7F02
	out (c), c
	out (c), a

	ld bc, $7F03
	out (c), c
	out (c), a

	ld bc, $7F04
	out (c), c
	out (c), a

	ld a, (__gx4000_text_highlight_ink)
	call __gx4000_palette_hw_from_firmware
	or $40

	ld bc, $7F05
	out (c), c
	out (c), a

	ld bc, $7F06
	out (c), c
	out (c), a

	ld bc, $7F07
	out (c), c
	out (c), a

	ld bc, $7F08
	out (c), c
	out (c), a

	pop bc
	pop af
	ret

__gx4000_screen_palette_init:
	push af
	push bc
	push hl

	ld hl, __gx4000_default_screen_inks
	ld e, 0
.screen_ink_loop:
	ld a, e
	ld c, a
	ld b, $7F
	out (c), c
	ld a, (hl)
	or $40
	ld c, a
	out (c), c
	inc hl
	inc e
	ld a, e
	cp 16
	jr nz, .screen_ink_loop

	pop hl
	pop bc
	pop af
	ret

; Page the DF-selected cartridge bank into the banked C000-FFFF window used by
; the current cartridge runtime.
__gx4000_cart_window_enable:
	push bc
	ld a, (__gx4000_screen_mode)
	and $03
	or $84
	ld c, a
	ld b, $7F
	out (c), c
	pop bc
	ret

; Shared ROM-visible mapping helper used by the legacy ROM-font fallback path.
__gx4000_rom_mapping_enable:
	push bc
	ld a, (__gx4000_screen_mode)
	and $03
	or $88
	ld c, a
	ld b, $7F
	out (c), c
	pop bc
	ret

; Restore the normal RAM-visible mapping for the current screen mode after a
; temporary ROM-visible access.
__gx4000_rom_mapping_disable:
	push bc
	ld a, (__gx4000_screen_mode)
	and $03
	or $8C
	ld c, a
	ld b, $7F
	out (c), c
	pop bc
	ret

__gx4000_ram_bank_config_table:
	defb $C0, $C4, $C5, $C6, $C7, $CC, $CD, $CE, $CF

; Copy a zero-terminated string from the selected cartridge bank into RAM.
; Uses a one-byte mapping window so normal C calls never execute while the
; C000-FFFF bank window is held open.
; __ceepcee_bank_copy_cstr_arg_0 = bank id
; __ceepcee_bank_copy_cstr_arg_1 = source pointer in C000-FFFF window
; __ceepcee_bank_copy_cstr_arg_2 = destination RAM pointer
; __ceepcee_bank_copy_cstr_arg_3 = destination buffer length
ceepcee_bank_copy_cstr:
	push af
	push bc
	push de
	push hl
	di
	ld hl, (__ceepcee_bank_copy_cstr_arg_0)
	ld a, h
	or l
	jr z, .bank_ready
	ld de, __CEEPCEE_CART_BANK_BASE_ID
	add hl, de
.bank_ready:
	ld (__cpc_bank_select_arg_0), hl
	call cpc_bank_select

	ld bc, (__ceepcee_bank_copy_cstr_arg_3)
	ld a, b
	or c
	jr z, .write_term_only
	dec bc
	ld hl, (__ceepcee_bank_copy_cstr_arg_1)
	ld de, (__ceepcee_bank_copy_cstr_arg_2)

.copy_loop:
	ld a, (hl)

	or a
	jr z, .write_term
	ld (de), a
	inc hl
	inc de
	ld a, b
	or c
	jr z, .write_term
	dec bc
	jr .copy_loop

.write_term:
	xor a
	ld (de), a
	jr .done

.write_term_only:
	ld de, (__ceepcee_bank_copy_cstr_arg_2)
	xor a
	ld (de), a

.done:
	call __gx4000_rom_mapping_disable
	ei
	pop hl
	pop de
	pop bc
	pop af
	ld hl, 0
	ret

__gx4000_default_screen_inks:
	defb $00,$01,$01,$01,$02,$02,$06,$06
	defb $0C,$0A,$0A,$0E,$18,$18,$1A,$1A

__gx4000_default_crtc_vals:
	defb $3F,40,46,$8E,$26,0,25,30,0,7,0,0,$30,$00

; Render state variables
__cpc_text_render_glyph_base:    equ __gx4000_runtime_ram_base + $A7B0
__cpc_text_render_glyph_ptr:     equ __gx4000_runtime_ram_base + $A7B2
__cpc_text_render_screen_origin: equ __gx4000_runtime_ram_base + $A7B4
__cpc_text_render_screen_pos:    equ __gx4000_runtime_ram_base + $A7B6
__cpc_text_render_source_bytes_per_row: equ __gx4000_runtime_ram_base + $A7B8
__cpc_text_render_bytes_per_row: equ __gx4000_runtime_ram_base + $A7B9
__cpc_text_render_height:        equ __gx4000_runtime_ram_base + $A7BA
__cpc_text_render_char_count:    equ __gx4000_runtime_ram_base + $A7BB
__cpc_text_render_char_idx:      equ __gx4000_runtime_ram_base + $A7BC
__cpc_text_render_row_idx:       equ __gx4000_runtime_ram_base + $A7BD
__cpc_text_render_y_coord:       equ __gx4000_runtime_ram_base + $A7BE
__cpc_text_render_row_bytes:     equ __gx4000_runtime_ram_base + $A7BF
__cpc_text_render_font_source:   equ __gx4000_runtime_ram_base + $A7D8
__cpc_text_render_glyph_buffer:  equ __gx4000_runtime_ram_base + $A7E0

; Unlock sequence from CPC Plus docs/sample code
__gx4000_unlock_sequence:
	defb $FF,$00,$FF,$77,$B3,$51,$A8,$D4,$62,$39,$9C,$46,$2B,$15,$8A,$CD,$EE

__gx4000_interrupt_handler:
	ei
	reti

__gx4000_wait_vsync_start:
	push bc
	ld b, $F5
.wait_inactive:
	in a, (c)
	rra
	jr c, .wait_inactive
.wait_active:
	in a, (c)
	rra
	jr nc, .wait_active
	pop bc
	ret

__gx4000_wait_vsync_end:
	push bc
	ld b, $F5
.wait_active:
	in a, (c)
	rra
	jr c, .wait_active
	pop bc
	ret

; Argument storage (used by calling convention)
__cpc_init_arg_0: equ __gx4000_runtime_ram_base + $A600
__cpc_init_arg_1: equ __gx4000_runtime_ram_base + $A602
__cpc_input_poll_arg_0: equ __gx4000_runtime_ram_base + $A606
__cpc_input_up_arg_0: equ __gx4000_runtime_ram_base + $A608
__cpc_input_up_pressed_arg_0: equ __gx4000_runtime_ram_base + $A616
__cpc_input_down_arg_0: equ __gx4000_runtime_ram_base + $A60A
__cpc_input_down_pressed_arg_0: equ __gx4000_runtime_ram_base + $A618
__cpc_input_left_arg_0: equ __gx4000_runtime_ram_base + $A60C
__cpc_input_left_pressed_arg_0: equ __gx4000_runtime_ram_base + $A61A
__cpc_input_right_arg_0: equ __gx4000_runtime_ram_base + $A60E
__cpc_input_right_pressed_arg_0: equ __gx4000_runtime_ram_base + $A61C
__cpc_input_button1_arg_0: equ __gx4000_runtime_ram_base + $A610
__cpc_input_button2_arg_0: equ __gx4000_runtime_ram_base + $A612
__cpc_input_button2_pressed_arg_0: equ __gx4000_runtime_ram_base + $A61E
__cpc_input_start_arg_0: equ __gx4000_runtime_ram_base + $A614
__cpc_input_button1_pressed_arg_0: equ __gx4000_runtime_ram_base + $A604
__cpc_input_start_pressed_arg_0: equ __gx4000_runtime_ram_base + $A620
__cpc_bank_select_arg_0: equ __gx4000_runtime_ram_base + $A622
__cpc_sprite_show_arg_0: equ __gx4000_runtime_ram_base + $A616
__cpc_sprite_show_arg_1: equ __gx4000_runtime_ram_base + $A618
__cpc_sprite_move_arg_0: equ __gx4000_runtime_ram_base + $A61A
__cpc_sprite_move_arg_1: equ __gx4000_runtime_ram_base + $A61C
__cpc_sprite_move_arg_2: equ __gx4000_runtime_ram_base + $A61E
__cpc_sound_tone_arg_0: equ __gx4000_runtime_ram_base + $A620
__cpc_sound_tone_arg_1: equ __gx4000_runtime_ram_base + $A622
__cpc_sound_tone_arg_2: equ __gx4000_runtime_ram_base + $A624
__cpc_sound_silence_arg_0: equ __gx4000_runtime_ram_base + $A626
__cpc_font_select_arg_0: equ __gx4000_runtime_ram_base + $A628
__cpc_text_set_cursor_arg_0: equ __gx4000_runtime_ram_base + $A62A
__cpc_text_set_cursor_arg_1: equ __gx4000_runtime_ram_base + $A62C
__cpc_text_putc_arg_0: equ __gx4000_runtime_ram_base + $A630
__cpc_text_print_arg_0: equ __gx4000_runtime_ram_base + $A632
__cpc_text_render_custom_arg_0: equ __gx4000_runtime_ram_base + $A634
__cpc_text_render_custom_arg_1: equ __gx4000_runtime_ram_base + $A636
__cpc_text_render_custom_arg_2: equ __gx4000_runtime_ram_base + $A638
__cpc_text_render_custom_arg_3: equ __gx4000_runtime_ram_base + $A63A
__cpc_sound_play_sfx_arg_0: equ __gx4000_runtime_ram_base + $A63C
__cpc_sound_play_sfx_arg_1: equ __gx4000_runtime_ram_base + $A63E
__cpc_text_print_at_arg_0: equ __gx4000_runtime_ram_base + $A640
__cpc_text_print_at_arg_1: equ __gx4000_runtime_ram_base + $A642
__cpc_text_print_at_arg_2: equ __gx4000_runtime_ram_base + $A644
__cpc_raster_set_program_arg_0: equ __gx4000_runtime_ram_base + $A646
__cpc_raster_set_program_arg_1: equ __gx4000_runtime_ram_base + $A648
__cpc_raster_set_program_arg_2: equ __gx4000_runtime_ram_base + $A64A
__cpc_raster_set_program_arg_3: equ __gx4000_runtime_ram_base + $A64C
__cpc_palette_set_arg_0: equ __gx4000_runtime_ram_base + $A64E
__cpc_border_set_arg_0: equ __gx4000_runtime_ram_base + $A650
__cpc_text_set_ink_arg_0: equ __gx4000_runtime_ram_base + $A652
__cpc_text_set_paper_arg_0: equ __gx4000_runtime_ram_base + $A654
__cpc_pen_set_arg_0: equ __gx4000_runtime_ram_base + $A656
__cpc_pen_set_arg_1: equ __gx4000_runtime_ram_base + $A658
__cpc_raster_set_band_arg_0: equ __gx4000_runtime_ram_base + $A65A
__cpc_raster_set_band_arg_1: equ __gx4000_runtime_ram_base + $A65C
__cpc_raster_set_band_arg_2: equ __gx4000_runtime_ram_base + $A65E
__cpc_raster_set_band_arg_3: equ __gx4000_runtime_ram_base + $A660
__cpc_raster_set_band_arg_4: equ __gx4000_runtime_ram_base + $A662
__cpc_tilemap_draw_arg_0: equ __gx4000_runtime_ram_base + $A664
__cpc_tilemap_draw_arg_1: equ __gx4000_runtime_ram_base + $A666
__cpc_tilemap_draw_arg_2: equ __gx4000_runtime_ram_base + $A668
__cpc_tilemap_draw_arg_3: equ __gx4000_runtime_ram_base + $A66A
__cpc_tilemap_draw_arg_4: equ __gx4000_runtime_ram_base + $A6D6
__cpc_scroll_set_arg_0: equ __gx4000_runtime_ram_base + $A66C
__cpc_scroll_set_arg_1: equ __gx4000_runtime_ram_base + $A66E
__cpc_scroll_set_display_base_arg_0: equ __cpc_scroll_set_arg_0
__cpc_scroll_set_fine_arg_0: equ __cpc_scroll_set_arg_0
__cpc_scroll_set_fine_arg_1: equ __cpc_scroll_set_arg_1
__cpc_music_play_arg_0: equ __gx4000_runtime_ram_base + $A674
__cpc_music_play_arg_1: equ __gx4000_runtime_ram_base + $A676
__cpc_music_play_arg_2: equ __gx4000_runtime_ram_base + $A678
__ceepcee_bank_copy_cstr_arg_0: equ __gx4000_runtime_ram_base + $A67A
__ceepcee_bank_copy_cstr_arg_1: equ __gx4000_runtime_ram_base + $A67C
__ceepcee_bank_copy_cstr_arg_2: equ __gx4000_runtime_ram_base + $A67E
__ceepcee_bank_copy_cstr_arg_3: equ __gx4000_runtime_ram_base + $A680
__cpc_text_print_at_px_arg_0: equ __gx4000_runtime_ram_base + $A682
__cpc_text_print_at_px_arg_1: equ __gx4000_runtime_ram_base + $A684
__cpc_text_print_at_px_arg_2: equ __gx4000_runtime_ram_base + $A686
__cpc_sprite_set_zoom_arg_0: equ __gx4000_runtime_ram_base + $A688
__cpc_sprite_set_zoom_arg_1: equ __gx4000_runtime_ram_base + $A68A
__cpc_sprite_enable_arg_0: equ __gx4000_runtime_ram_base + $A68C
__cpc_sprite_disable_arg_0: equ __gx4000_runtime_ram_base + $A68E
__gx4000_raster_line_handler_table: equ __gx4000_runtime_ram_base + $A690
__gx4000_raster_line_handler_count: equ __gx4000_runtime_ram_base + $A6B0
__cpc_raster_set_line_handler_arg_0: equ __gx4000_runtime_ram_base + $A6D8
__cpc_raster_set_line_handler_arg_1: equ __gx4000_runtime_ram_base + $A6DA
__cpc_raster_clear_line_handler_arg_0: equ __gx4000_runtime_ram_base + $A6DC
__gx4000_tilemap_width: equ __gx4000_runtime_ram_base + $A6DE
__gx4000_tilemap_height: equ __gx4000_runtime_ram_base + $A6DF
__gx4000_tilemap_data: equ __gx4000_runtime_ram_base + $A6E0
__cpc_tilemap_init_arg_0: equ __gx4000_runtime_ram_base + $A6E2
__cpc_tilemap_init_arg_1: equ __gx4000_runtime_ram_base + $A6E4
__cpc_tilemap_set_data_arg_0: equ __gx4000_runtime_ram_base + $A6E6
__cpc_tilemap_get_tile_arg_0: equ __gx4000_runtime_ram_base + $A6E8
__cpc_tilemap_get_tile_arg_1: equ __gx4000_runtime_ram_base + $A6EA
__cpc_tilemap_set_tile_arg_0: equ __gx4000_runtime_ram_base + $A6EC
__cpc_tilemap_set_tile_arg_1: equ __gx4000_runtime_ram_base + $A6EE
__cpc_tilemap_set_tile_arg_2: equ __gx4000_runtime_ram_base + $A6F0
__cpc_tilemap_draw_viewport_arg_0: equ __gx4000_runtime_ram_base + $A6F2
__cpc_tilemap_draw_viewport_arg_1: equ __gx4000_runtime_ram_base + $A6F4
__cpc_tilemap_draw_viewport_arg_2: equ __gx4000_runtime_ram_base + $A6F6
__cpc_tilemap_clear_arg_0: equ __gx4000_runtime_ram_base + $A6F8
__cpc_screen_clear_mode0_arg_0: equ __gx4000_runtime_ram_base + $A6FA
__cpc_sprite_palette_set_plus_arg_0: equ __gx4000_runtime_ram_base + $A6FC
__cpc_sprite_pixels_set_arg_0: equ __gx4000_runtime_ram_base + $A6FE
__cpc_sprite_pixels_set_id_arg_0: equ __gx4000_runtime_ram_base + $A702
__cpc_sprite_pixels_set_id_arg_1: equ __gx4000_runtime_ram_base + $A704
__cpc_split_set_arg_0: equ __gx4000_runtime_ram_base + $A70C
__cpc_split_set_arg_1: equ __gx4000_runtime_ram_base + $A70E
__cpc_split_set_arg_2: equ __gx4000_runtime_ram_base + $A710
__cpc_crtc_set_register_arg_0: equ __gx4000_runtime_ram_base + $A712
__cpc_crtc_set_register_arg_1: equ __gx4000_runtime_ram_base + $A714
__cpc_ram_bank_select_arg_0: equ __gx4000_runtime_ram_base + $A716
__cpc_sprite_collides_arg_0: equ __gx4000_runtime_ram_base + $A5C6
__cpc_sprite_collides_arg_1: equ __gx4000_runtime_ram_base + $A5C8
__cpc_sprite_collides_arg_2: equ __gx4000_runtime_ram_base + $A5CA
__gx4000_sprite_collision_x_a: equ __gx4000_runtime_ram_base + $A5CC
__gx4000_sprite_collision_y_a: equ __gx4000_runtime_ram_base + $A5CE
__gx4000_sprite_collision_x_b: equ __gx4000_runtime_ram_base + $A5D0
__gx4000_sprite_collision_y_b: equ __gx4000_runtime_ram_base + $A5D2
__gx4000_sprite_collision_threshold: equ __gx4000_runtime_ram_base + $A5D4
__cpc_sw_sprite_draw_opaque_mode0_arg_0: equ __gx4000_runtime_ram_base + $A5B0
__cpc_sw_sprite_draw_opaque_mode0_arg_1: equ __gx4000_runtime_ram_base + $A5B2
__cpc_sw_sprite_draw_opaque_mode0_arg_2: equ __gx4000_runtime_ram_base + $A5B4
__cpc_sw_sprite_draw_opaque_mode0_arg_3: equ __gx4000_runtime_ram_base + $A5B6
__cpc_sw_sprite_draw_opaque_mode0_arg_4: equ __gx4000_runtime_ram_base + $A5B8
__cpc_sw_sprite_draw_masked_mode0_arg_0: equ __gx4000_runtime_ram_base + $A5BA
__cpc_sw_sprite_draw_masked_mode0_arg_1: equ __gx4000_runtime_ram_base + $A5BC
__cpc_sw_sprite_draw_masked_mode0_arg_2: equ __gx4000_runtime_ram_base + $A5BE
__cpc_sw_sprite_draw_masked_mode0_arg_3: equ __gx4000_runtime_ram_base + $A5C0
__cpc_sw_sprite_draw_masked_mode0_arg_4: equ __gx4000_runtime_ram_base + $A5C2
__cpc_sw_sprite_draw_masked_mode0_arg_5: equ __gx4000_runtime_ram_base + $A5C4
__gx4000_scroll_offset_chars: equ __gx4000_runtime_ram_base + $A670
__gx4000_scroll_fine_x: equ __gx4000_runtime_ram_base + $A672
__gx4000_scroll_enabled: equ __gx4000_runtime_ram_base + $A673
__gx4000_scroll_fine_y: equ __gx4000_runtime_ram_base + $A7D6
	ld b, 200
.clear_bitmap_row_loop:
	push bc
	push hl
	ld a, (__cpc_screen_clear_mode0_arg_0)
	ld (hl), a
	ld d, h
	ld e, l
	inc de
	ld bc, 79
	ldir
	pop hl
	call __gx4000_scr_next_line
	pop bc
	djnz .clear_bitmap_row_loop

	pop hl
	pop de
	pop bc
	pop af
	ret

__gx4000_palette_hw_from_firmware:
	cp 27
	jr c, .in_range
	xor a
.in_range:
	push hl
	push de
	ld e, a
	ld d, 0
	ld hl, __gx4000_firmware_ink_to_hw
	add hl, de
	ld a, (hl)
	pop de
	pop hl
	ret

__gx4000_firmware_ink_to_hw:
	defb $54,$44,$55,$5C,$58,$5D,$4C,$45,$4D
	defb $56,$46,$57,$5E,$40,$5F,$4E,$47,$4F
	defb $52,$42,$53,$5A,$59,$5B,$4A,$43,$4B

cpc_raster_set_band:
	push af
	push bc
	push de
	push hl
	di
	ld a, (__cpc_raster_set_band_arg_0)
	cp 4
	jp nc, .done
	ld c, a
	ld b, 0
	ld hl, (__cpc_raster_set_band_arg_3)
	ld a, h
	or l
	jp z, .disable_slot
	ld a, (__cpc_raster_set_band_arg_4)
	or a
	jp z, .disable_slot
	ld hl, __gx4000_raster_pen
	add hl, bc
	ld a, (__cpc_raster_set_band_arg_1)
	and $0F
	ld (hl), a
	ld hl, __gx4000_raster_start_line
	add hl, bc
	ld a, (__cpc_raster_set_band_arg_2)
	ld (hl), a
	ld hl, __gx4000_raster_count
	add hl, bc
	ld a, (__cpc_raster_set_band_arg_4)
	ld (hl), a
	ld a, c
	add a, a
	ld e, a
	ld d, 0
	ld hl, __gx4000_raster_colors_ptr
	add hl, de
	ld de, (__cpc_raster_set_band_arg_3)
	ld (hl), e
	inc hl
	ld (hl), d
	ld hl, __gx4000_raster_enabled
	add hl, bc
	ld a, 1
	ld (hl), a
	ld a, c
	or a
	jr nz, .done
	call __gx4000_pagein_asic
	ld a, (__cpc_raster_set_band_arg_2)
	ld ($6800), a
	call __gx4000_pageout_asic
	jp .done
.disable_slot:
	ld hl, __gx4000_raster_enabled
	add hl, bc
	xor a
	ld (hl), a
	ld hl, __gx4000_raster_count
	add hl, bc
	ld (hl), a
	ld a, c
	add a, a
	ld e, a
	ld d, 0
	ld hl, __gx4000_raster_colors_ptr
	add hl, de
	xor a
	ld (hl), a
	inc hl
	ld (hl), a
	ld a, c
	or a
	jr nz, .done
	call __gx4000_pagein_asic
	xor a
	ld ($6800), a
	call __gx4000_pageout_asic
.done:
	ei
	pop hl
	pop de
	pop bc
	pop af
	ret

; =============================================================================
; cpc_raster_set_line_handler(uint8_t line, void (*handler)(void))
; Installs a handler function to execute on a specific raster line.
; Stores up to 16 handlers in a runtime table.
; =============================================================================
cpc_raster_set_line_handler:
	push af
	push bc
	push de
	push hl
	di
	
	ld a, (__cpc_raster_set_line_handler_arg_0)
	ld c, a
	ld hl, (__cpc_raster_set_line_handler_arg_1)
	
	; Check if handler already exists for this line
	ld a, (__gx4000_raster_line_handler_count)
	ld b, a
	or a
	jr z, .add_new_handler
	
	ld de, __gx4000_raster_line_handler_table
.search_loop:
	ld a, (de)
	cp c
	jr z, .update_existing
	ld a, 3
	add a, e
	ld e, a
	adc a, d
	sub e
	ld d, a
	djnz .search_loop
	
.add_new_handler:
	; Check if table is full (max 16 handlers)
	ld a, (__gx4000_raster_line_handler_count)
	cp 16
	jr nc, .done
	
	; Add new entry at end of table
	ld a, (__gx4000_raster_line_handler_count)
	ld b, 0
	ld c, a
	ld a, c
	add a, a
	ld c, a
	add a, c
	ld c, a
	ld de, __gx4000_raster_line_handler_table
	ld a, e
	add a, c
	ld e, a
	ld a, d
	adc a, 0
	ld d, a
	
	ld a, (__cpc_raster_set_line_handler_arg_0)
	ld (de), a
	inc de
	ld a, l
	ld (de), a
	inc de
	ld a, h
	ld (de), a
	
	ld a, (__gx4000_raster_line_handler_count)
	inc a
	ld (__gx4000_raster_line_handler_count), a
	jr .done
	
.update_existing:
	; Update handler pointer for existing line
	inc de
	ld a, l
	ld (de), a
	inc de
	ld a, h
	ld (de), a
	
.done:
	ei
	pop hl
	pop de
	pop bc
	pop af
	ret

; =============================================================================
; cpc_raster_clear_line_handler(uint8_t line)
; Removes the handler function for a specific raster line.
; =============================================================================
cpc_raster_clear_line_handler:
	push af
	push bc
	push de
	push hl
	di
	
	ld a, (__cpc_raster_clear_line_handler_arg_0)
	ld c, a
	
	ld a, (__gx4000_raster_line_handler_count)
	or a
	jr z, .done
	ld b, a
	
	ld de, __gx4000_raster_line_handler_table
.search_loop:
	ld a, (de)
	cp c
	jr z, .found
	ld a, 3
	add a, e
	ld e, a
	adc a, d
	sub e
	ld d, a
	djnz .search_loop
	jr .done
	
.found:
	; Found entry - mark as inactive by setting line to 0xFF
	ld a, 0xFF
	ld (de), a
	
	ld a, (__gx4000_raster_line_handler_count)
	dec a
	ld (__gx4000_raster_line_handler_count), a
	
.done:
	ei
	pop hl
	pop de
	pop bc
	pop af
	ret

; =============================================================================
; cpc_raster_get_current_line(void)
; Returns the current raster line being displayed (0..223) in register A.
; =============================================================================
cpc_raster_get_current_line:
	push bc
	push de
	push hl
	
	call __gx4000_pagein_asic
	ld a, ($6802)
	call __gx4000_pageout_asic
	
	pop hl
	pop de
	pop bc
	ret

; =============================================================================
; cpc_raster_set_program(uint8_t pen, uint8_t start_line, const uint16_t* colors, uint8_t count)
; Installs a simple CPC+ raster program for a single pen.
; This convenience wrapper clears all raster bands and uses slot 0.
; =============================================================================
cpc_raster_set_program:
	push af
	push bc
	push de
	push hl
	call cpc_raster_disable
	xor a
	ld (__cpc_raster_set_band_arg_0), a
	ld a, (__cpc_raster_set_program_arg_0)
	ld (__cpc_raster_set_band_arg_1), a
	ld a, (__cpc_raster_set_program_arg_1)
	ld (__cpc_raster_set_band_arg_2), a
	ld hl, (__cpc_raster_set_program_arg_2)
	ld (__cpc_raster_set_band_arg_3), hl
	ld a, (__cpc_raster_set_program_arg_3)
	ld (__cpc_raster_set_band_arg_4), a
	call cpc_raster_set_band
.done:
	pop hl
	pop de
	pop bc
	pop af
	ret

; =============================================================================
; cpc_raster_disable(void)
; =============================================================================
cpc_raster_disable:
	push af
	push bc
	push de
	push hl
	di
	xor a
	ld hl, __gx4000_raster_enabled
	ld (hl), a
	ld de, __gx4000_raster_enabled+1
	ld bc, __gx4000_raster_colors_ptr+8-__gx4000_raster_enabled
	ldir
	call __gx4000_pagein_asic
	xor a
	ld ($6800), a
	call __gx4000_pageout_asic
	ei
	pop hl
	pop de
	pop bc
	pop af
	ret

; =============================================================================
; cpc_tilemap_draw(const uint8_t* tiles, const uint8_t* tilemap,
;                  uint8_t map_width_tiles, uint8_t view_x_tiles, uint8_t view_y_tiles)
; Draws a fixed 20x12 tilemap in mode 0 using 8x16 pre-encoded tiles.
; This matches docs/tilemap.asm: a normal 160x200 mode 0 screen at C000,
; which holds 20 tiles across at 4 bytes per tile row.
; Each tile uses 64 bytes: 4 bytes per row for 16 rows.
; =============================================================================
cpc_tilemap_draw:
	push af
	push bc
	push de
	push hl
	push ix

	ld ix, (__cpc_tilemap_draw_arg_1)
	ld a, (__cpc_tilemap_draw_arg_4)
	or a
	jr z, .have_map_row
	ld b, a
	ld a, (__cpc_tilemap_draw_arg_2)
	ld e, a
	ld d, 0
.seek_map_row:
	add ix, de
	djnz .seek_map_row
.have_map_row:
	ld a, (__cpc_tilemap_draw_arg_3)
	ld e, a
	ld d, 0
	add ix, de

	ld hl, $C000
	ld b, 12
.row_loop:
	push bc
	push hl
	push ix
	ld c, 20
.col_loop:
	ld a, (ix+0)
	inc ix
	push bc
	push hl
	call __gx4000_tile_data_ptr
	call __gx4000_tile_draw_8x16_mode0
	pop hl
	ld bc, 4
	add hl, bc
	pop bc
	dec c
	jr nz, .col_loop
	pop ix
	pop hl
	ld a, (__cpc_tilemap_draw_arg_2)
	ld e, a
	ld d, 0
	add ix, de
	ld a, 16
.advance_rows:
	push af
	call __gx4000_scr_next_line
	pop af
	dec a
	jr nz, .advance_rows
	pop bc
	djnz .row_loop

	pop ix
	pop hl
	pop de
	pop bc
	pop af
	ret

__gx4000_tile_data_ptr:
	push hl
	push bc
	ld l, a
	ld h, 0
	add hl, hl
	add hl, hl
	add hl, hl
	add hl, hl
	add hl, hl
	add hl, hl
	ld de, (__cpc_tilemap_draw_arg_0)
	add hl, de
	ex de, hl
	pop bc
	pop hl
	ret

__gx4000_tile_draw_8x16_mode0:
	push bc
	ld b, 16
.tile_row:
	push bc
	push hl
	ld b, 4
.tile_copy:
	ld a, (de)
	ld (hl), a
	inc de
	inc hl
	djnz .tile_copy
	pop hl
	call __gx4000_scr_next_line
	pop bc
	djnz .tile_row
	pop bc
	ret

; =============================================================================
; cpc_sw_sprite_draw_opaque_mode0(const uint8_t* pixels,
;                                 uint8_t width_bytes,
;                                 uint8_t height_lines,
;                                 uint16_t screen_addr,
;                                 uint8_t source_stride)
; Draws a raw opaque mode 0 sprite using screen-ready bytes.
; The caller provides the destination screen address and the source row stride.
; =============================================================================
cpc_sw_sprite_draw_opaque_mode0:
	push af
	push bc
	push de
	push hl
	push ix

	ld ix, (__cpc_sw_sprite_draw_opaque_mode0_arg_0)
	ld hl, (__cpc_sw_sprite_draw_opaque_mode0_arg_3)
	ld a, (__cpc_sw_sprite_draw_opaque_mode0_arg_2)
	or a
	jr z, .done
	ld b, a

.row_loop:
	push bc
	push hl
	ld a, (__cpc_sw_sprite_draw_opaque_mode0_arg_1)
	ld c, a
	or a
	jr z, .row_advanced

.byte_loop:
	ld a, (ix+0)
	inc ix
	ld (hl), a
	inc hl
	dec c
	jr nz, .byte_loop

.row_advanced:
	pop hl
	ld a, (__cpc_sw_sprite_draw_opaque_mode0_arg_1)
	neg
	ld e, a
	ld a, (__cpc_sw_sprite_draw_opaque_mode0_arg_4)
	add a, e
	ld e, a
	ld d, 0
	add ix, de
	call __gx4000_scr_next_line
	pop bc
	djnz .row_loop

.done:
	pop ix
	pop hl
	pop de
	pop bc
	pop af
	ret

; =============================================================================
; cpc_sw_sprite_draw_masked_mode0(const uint8_t* pixels,
;                                 const uint8_t* masks,
;                                 uint8_t width_bytes,
;                                 uint8_t height_lines,
;                                 uint16_t screen_addr,
;                                 uint8_t source_stride)
; Draws a raw masked mode 0 sprite using screen-ready bytes and precomputed
; mask bytes. Each destination byte is updated as: (screen & mask) | pixel.
; =============================================================================
cpc_sw_sprite_draw_masked_mode0:
	push af
	push bc
	push de
	push hl
	push ix
	push iy

	ld ix, (__cpc_sw_sprite_draw_masked_mode0_arg_0)
	ld iy, (__cpc_sw_sprite_draw_masked_mode0_arg_1)
	ld hl, (__cpc_sw_sprite_draw_masked_mode0_arg_4)
	ld a, (__cpc_sw_sprite_draw_masked_mode0_arg_3)
	or a
	jr z, .done
	ld b, a

.row_loop:
	push bc
	push hl
	ld a, (__cpc_sw_sprite_draw_masked_mode0_arg_2)
	ld c, a
	or a
	jr z, .row_advanced

.byte_loop:
	ld a, (iy+0)
	and (hl)
	ld d, a
	ld a, (ix+0)
	or d
	ld (hl), a
	inc ix
	inc iy
	inc hl
	dec c
	jr nz, .byte_loop

.row_advanced:
	pop hl
	ld a, (__cpc_sw_sprite_draw_masked_mode0_arg_2)
	neg
	ld e, a
	ld a, (__cpc_sw_sprite_draw_masked_mode0_arg_5)
	add a, e
	ld e, a
	ld d, 0
	add ix, de
	add iy, de
	call __gx4000_scr_next_line
	pop bc
	djnz .row_loop

.done:
	pop iy
	pop ix
	pop hl
	pop de
	pop bc
	pop af
	ret

; =============================================================================
; cpc_tilemap_init(uint8_t width_tiles, uint8_t height_tiles)
; Initializes tilemap state with given dimensions.
; =============================================================================
cpc_tilemap_init:
	push af
	push hl
	
	ld a, (__cpc_tilemap_init_arg_0)
	ld (__gx4000_tilemap_width), a
	ld a, (__cpc_tilemap_init_arg_1)
	ld (__gx4000_tilemap_height), a
	
	pop hl
	pop af
	ret

; =============================================================================
; cpc_tilemap_set_data(const uint8_t* tilemap_data)
; Sets the tilemap data pointer for subsequent operations.
; =============================================================================
cpc_tilemap_set_data:
	push hl
	
	ld hl, (__cpc_tilemap_set_data_arg_0)
	ld (__gx4000_tilemap_data), hl
	
	pop hl
	ret

; =============================================================================
; cpc_tilemap_get_tile(uint8_t x_tiles, uint8_t y_tiles)
; Returns tile index at given coordinates (result in A, or 0xFF if out of bounds).
; =============================================================================
cpc_tilemap_get_tile:
	push bc
	push de
	push hl
	
	ld a, (__cpc_tilemap_get_tile_arg_0)
	ld c, a
	ld a, (__cpc_tilemap_get_tile_arg_1)
	ld b, a
	
	; Check bounds (reject x >= width, y >= height)
	ld a, (__gx4000_tilemap_width)
	cp c
	jr z, .out_of_bounds
	jr c, .out_of_bounds
	ld a, (__gx4000_tilemap_height)
	cp b
	jr z, .out_of_bounds
	jr c, .out_of_bounds
	
	; Calculate offset: y * width + x
	ld hl, 0
	ld a, b
	or a
	jr z, .mul_done
	ld b, a
	ld a, (__gx4000_tilemap_width)
	ld e, a
	ld d, 0
.mul_loop:
	add hl, de
	djnz .mul_loop
.mul_done:
	ld a, c
	ld e, a
	ld d, 0
	add hl, de
	
	; Load tile data pointer and read value
	ld de, (__gx4000_tilemap_data)
	add hl, de
	ld a, (hl)
	jr .done
	
.out_of_bounds:
	ld a, 0xFF
	
.done:
	pop hl
	pop de
	pop bc
	ret

; =============================================================================
; cpc_tilemap_set_tile(uint8_t x_tiles, uint8_t y_tiles, uint8_t tile_id)
; Updates a single tile at given coordinates.
; =============================================================================
cpc_tilemap_set_tile:
	push bc
	push de
	push hl
	
	ld a, (__cpc_tilemap_set_tile_arg_0)
	ld c, a
	ld a, (__cpc_tilemap_set_tile_arg_1)
	ld b, a
	
	; Check bounds (reject x >= width, y >= height)
	ld a, (__gx4000_tilemap_width)
	cp c
	jr z, .done
	jr c, .done
	ld a, (__gx4000_tilemap_height)
	cp b
	jr z, .done
	jr c, .done
	
	; Calculate offset: y * width + x
	ld hl, 0
	
	ld a, b
	or a
	jr z, .skip_y_mul
	ld b, a
	ld a, (__gx4000_tilemap_width)
	ld d, 0
	ld e, a
.y_mul_loop:
	add hl, de
	djnz .y_mul_loop
.skip_y_mul:
	; Add x
	ld a, c
	ld e, a
	ld d, 0
	add hl, de
	
	; Write to tilemap
	ld de, (__gx4000_tilemap_data)
	add hl, de
	ld a, (__cpc_tilemap_set_tile_arg_2)
	ld (hl), a
	
.done:
	pop hl
	pop de
	pop bc
	ret

; =============================================================================
; cpc_tilemap_draw_viewport(const uint8_t* tiles, uint16_t view_x_tiles, uint16_t view_y_tiles)
; Draws the visible viewport of the tilemap with scrolling support.
; Draws a fixed 20x12 viewport (standard mode 0 screen).
; =============================================================================
cpc_tilemap_draw_viewport:
	push af
	push hl

	; Reuse the proven cpc_tilemap_draw path with stored tilemap state.
	ld hl, (__cpc_tilemap_draw_viewport_arg_0)
	ld (__cpc_tilemap_draw_arg_0), hl
	ld hl, (__gx4000_tilemap_data)
	ld (__cpc_tilemap_draw_arg_1), hl
	ld a, (__gx4000_tilemap_width)
	ld l, a
	ld h, 0
	ld (__cpc_tilemap_draw_arg_2), hl
	ld hl, (__cpc_tilemap_draw_viewport_arg_1)
	ld (__cpc_tilemap_draw_arg_3), hl
	ld hl, (__cpc_tilemap_draw_viewport_arg_2)
	ld (__cpc_tilemap_draw_arg_4), hl
	call cpc_tilemap_draw

	pop hl
	pop af
	ret

__gx4000_tile_data_ptr_viewport:
	push hl
	push bc
	ld l, a
	ld h, 0
	add hl, hl
	add hl, hl
	add hl, hl
	add hl, hl
	add hl, hl
	add hl, hl
	ld de, (__cpc_tilemap_draw_viewport_arg_0)
	add hl, de
	ex de, hl
	pop bc
	pop hl
	ret

; =============================================================================
; cpc_tilemap_clear(uint8_t tile_id)
; Clears entire tilemap to a specific tile index.
; =============================================================================
cpc_tilemap_clear:
	push af
	push bc
	push de
	push hl
	
	ld hl, (__gx4000_tilemap_data)
	ld a, (__gx4000_tilemap_height)
	ld b, a
	or a
	jr z, .done
.row_loop:
	push bc
	ld a, (__gx4000_tilemap_width)
	ld c, a
	or a
	jr z, .next_row
.fill_loop:
	ld a, (__cpc_tilemap_clear_arg_0)
	ld (hl), a
	inc hl
	dec c
	jr nz, .fill_loop
.next_row:
	pop bc
	djnz .row_loop

.done:
	pop hl
	pop de
	pop bc
	pop af
	ret

; =============================================================================
; cpc_scroll_set_display_base(uint16_t crtc_offset_chars)
; Sets the coarse display-base offset written into CRTC R12/R13.
; =============================================================================
__gx4000_scroll_set_display_base_hl:
	ld (__gx4000_scroll_offset_chars), hl
	ret

cpc_scroll_set_display_base:
	push hl

	ld hl, (__cpc_scroll_set_display_base_arg_0)
	call __gx4000_scroll_set_display_base_hl

	pop hl
	ret

; =============================================================================
; cpc_scroll_set_fine(uint8_t x_offset, uint8_t y_offset)
; Sets CPC+ fine X/Y scroll phases and enables the fine-scroll register.
; =============================================================================
__gx4000_scroll_set_fine_ac:
	and $0F
	ld (__gx4000_scroll_fine_x), a
	ld a, c
	and $0F
	ld (__gx4000_scroll_fine_y), a
	ld a, 1
	ld (__gx4000_scroll_enabled), a
	ret

cpc_scroll_set_fine:
	push af
	push bc

	ld a, (__cpc_scroll_set_fine_arg_0)
	ld c, a
	ld a, (__cpc_scroll_set_fine_arg_1)
	ld b, a
	ld a, c
	ld c, b
	call __gx4000_scroll_set_fine_ac

	pop bc
	pop af
	ret

; =============================================================================
; cpc_scroll_disable(void)
; Disables CPC+ fine scroll while preserving the current coarse display base.
; =============================================================================
__gx4000_scroll_disable:
	xor a
	ld (__gx4000_scroll_enabled), a
	ret

cpc_scroll_disable:
	jp __gx4000_scroll_disable

; =============================================================================
; cpc_scroll_set(uint16_t crtc_offset_chars, uint8_t pixel_offset)
; Compatibility helper: coarse display base + horizontal fine scroll.
; =============================================================================
__gx4000_scroll_set_hla:
	ld (__gx4000_scroll_offset_chars), hl
	and $0F
	ld (__gx4000_scroll_fine_x), a
	xor a
	ld (__gx4000_scroll_fine_y), a
	ld a, 1
	ld (__gx4000_scroll_enabled), a
	ret

cpc_scroll_set:
	push af
	push hl

	ld hl, (__cpc_scroll_set_arg_0)
	ld a, (__cpc_scroll_set_arg_1)
	call __gx4000_scroll_set_hla

	pop hl
	pop af
	ret

__gx4000_apply_scroll_state:
	push af
	push bc
	push de
	push hl

	ld a, (__gx4000_split_enabled)
	or a
	jr z, .normal_crtc_base
	ld hl, (__gx4000_split_top_raw)
	jr .write_crtc_base
.normal_crtc_base:
	ld hl, (__gx4000_scroll_offset_chars)
	ld a, h
	and $0F
	or $30
	ld h, a
.write_crtc_base:

	ld bc, $BC0C
	out (c), c
	inc b
	out (c), h
	dec b
	inc c
	out (c), c
	inc b
	out (c), l

	call __gx4000_unlock_asic
	call __gx4000_pagein_asic
	ld a, (__gx4000_scroll_fine_y)
	and $07
	add a, a
	add a, a
	add a, a
	add a, a
	ld b, a
	ld a, (__gx4000_scroll_fine_x)
	and $0F
	or b
	ld b, a
	ld a, (__gx4000_scroll_enabled)
	or a
	jr z, .fine_disabled
	ld a, b
	or $80
	jr .write_scroll
.fine_disabled:
	xor a
.write_scroll:
	ld ($6804), a
	ld a, (__gx4000_split_enabled)
	or a
	jr z, .split_disabled
	ld a, (__gx4000_split_line)
	ld ($6801), a
	ld hl, (__gx4000_split_bottom_raw)
	ld de, (__gx4000_scroll_offset_chars)
	add hl, de
	ld a, h
	ld ($6802), a
	ld a, l
	ld ($6803), a
	jr .after_split
.split_disabled:
	xor a
	ld ($6801), a
.after_split:
	call __gx4000_pageout_asic

	pop hl
	pop de
	pop bc
	pop af
	ret

; =============================================================================
; cpc_split_set(uint8_t line, uint16_t top_crtc_base_raw, uint16_t bottom_crtc_base_raw)
; Configures the CPC+ hardware split. The base values are raw CRTC display-start
; values, for example $1000 for &4000 and $3000 for &C000.
; =============================================================================
cpc_split_set:
	push af
	push bc
	push hl

	ld a, (__cpc_split_set_arg_0)
	ld (__gx4000_split_line), a
	ld hl, (__cpc_split_set_arg_1)
	ld (__gx4000_split_top_raw), hl
	ld hl, (__cpc_split_set_arg_2)
	ld (__gx4000_split_bottom_raw), hl
	ld a, 1
	ld (__gx4000_split_enabled), a

	ld hl, (__gx4000_split_top_raw)
	ld bc, $BC0C
	out (c), c
	inc b
	out (c), h
	dec b
	inc c
	out (c), c
	inc b
	out (c), l

	xor a
	ld (__gx4000_asic_unlocked), a
	call __gx4000_unlock_asic
	call __gx4000_pagein_asic
	ld a, (__gx4000_split_line)
	ld ($6801), a
	ld hl, (__gx4000_split_bottom_raw)
	ld a, h
	ld ($6802), a
	ld a, l
	ld ($6803), a
	call __gx4000_pageout_asic

	pop hl
	pop bc
	pop af
	ret

; =============================================================================
; cpc_split_disable(void)
; Disables the CPC+ hardware split and restores the normal C000-relative scroll path.
; =============================================================================
cpc_split_disable:
	push af
	push bc
	push hl
	xor a
	ld (__gx4000_split_enabled), a
	ld (__gx4000_split_line), a

	ld hl, (__gx4000_scroll_offset_chars)
	ld a, h
	and $0F
	or $30
	ld h, a
	ld bc, $BC0C
	out (c), c
	inc b
	out (c), h
	dec b
	inc c
	out (c), c
	inc b
	out (c), l

	call __gx4000_unlock_asic
	call __gx4000_pagein_asic
	xor a
	ld ($6801), a
	call __gx4000_pageout_asic

	pop hl
	pop bc
	pop af
	ret

; =============================================================================
; cpc_crtc_set_register(uint8_t reg, uint8_t value)
; Minimal CRTC register write helper for display geometry tweaks.
; =============================================================================
cpc_crtc_set_register:
	push af
	push bc

	ld a, (__cpc_crtc_set_register_arg_0)
	and $1F
	ld c, a
	ld b, $BC
	out (c), c
	inc b
	ld a, (__cpc_crtc_set_register_arg_1)
	out (c), a

	pop bc
	pop af
	ret

; =============================================================================
; __gx4000_psg_write(A = register, E = value)
; Writes to PSG register through the CPC PPI/AY handshake.
; =============================================================================
__gx4000_psg_write:
	push af
	push bc
	ld d, a

	; Ensure PPI port A is in output mode before driving AY register/data.
	ld bc, $F782
	out (c), c

	; Put the AY register index on port A, then latch "select register".
	ld b, $F4
	ld c, d
	out (c), c
	ld bc, $F6C0
	out (c), c
	ld bc, $F600
	out (c), c

	; Assert the AY write strobe, then drive the register value on port A.
	ld bc, $F680
	out (c), c
	ld b, $F4
	ld c, e
	out (c), c
	ld bc, $F600
	out (c), c
	pop bc
	pop af
	ret

; =============================================================================
; cpc_sound_set_tempo(uint8_t ticks_per_step)
; =============================================================================
cpc_sound_set_tempo:
	push af
	ld hl, (__cpc_sound_set_tempo_arg_0)
	ld a, l
	or a
	jr nz, .set_tempo
	ld a, 1
.set_tempo:
	ld (__gx4000_music_tempo), a
	pop af
	ret

__cpc_sound_set_tempo_arg_0: equ __gx4000_runtime_ram_base + $A656

; Reserved mutable storage backing the runtime state and argument map above.
; Size covers the historical $A500..$A7FF window plus sprite upload staging.
__gx4000_runtime_storage:
	defs $0400

; =============================================================================
; cpc_sound_play_sfx - already exists earlier in file
; cpc_music_tick - already exists in vblank_wait, hooked there
; =============================================================================
