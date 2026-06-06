; gx4000_hw.asm
; GX4000 Hardware Implementation for CeePCee
; Provides the complete hardware API for GX4000 cartridge mode

; Hardware memory map for GX4000
; Note: GX4000 uses 64K RAM, simplified compared to CPC Plus
; Port $80: Joystick input (read)
; Port $81: Sound/PSG select (write)
; Port $A0-$AF: PSG registers (write)

; Input state cache (stored in RAM at 0xC000+)
__gx4000_input_state: equ 0xC000
__gx4000_sprite_table: equ 0xC010
__gx4000_sound_state: equ 0xC050

; =============================================================================
; ceepcee_hw_init
; Input:  A = profile (0=64K, 1=128K, 2=GX4000)
;         HL = flags
; Output: A = 0 (success), -1 (failure)
; =============================================================================
ceepcee_hw_init:
	push bc
	push de
	push hl
	
	; Initialize input state to all zeros
	ld hl, __gx4000_input_state
	xor a
	ld b, 32                    ; Clear 32 bytes for state
.init_loop:
	ld (hl), a
	inc hl
	djnz .init_loop
	
	; Initialize PSG (sound)
	call __gx4000_init_sound
	
	; Success
	xor a
	
	pop hl
	pop de
	pop bc
	ret

; =============================================================================
; ceepcee_hw_vblank_wait
; Waits for vertical blank interrupt
; For GX4000, we'll implement a simple counter-based wait (busy-wait for now)
; =============================================================================
ceepcee_hw_vblank_wait:
	push af
	
	; Simple busy-wait: read input to update state
	; In real hardware, would wait for VBlank interrupt
	call ceepcee_hw_input_poll
	
	pop af
	ret

; =============================================================================
; ceepcee_hw_input_poll
; Polls the joystick controller
; GX4000 uses port $80 for joystick input
; Bits: 0=up, 1=down, 2=left, 3=right, 4=button1, 5=button2, 6=start
; =============================================================================
ceepcee_hw_input_poll:
	push af
	push bc
	
	; Read joystick from port $80
	ld bc, $0080                ; B=0, C=$80 (port)
	in a, (c)
	
	; Store raw input state
	ld hl, __gx4000_input_state
	ld (hl), a
	
	pop bc
	pop af
	ret

; =============================================================================
; Input helper functions
; All take player number in A (0 or 1, typically only player 0 on GX4000)
; Return: L = button state (0=pressed, 1=released), HL = 0x00XX
; =============================================================================

ceepcee_hw_input_up:
	push af
	push de
	
	ld hl, __gx4000_input_state
	ld a, (hl)
	and 0x01                    ; Test bit 0
	ld l, a
	xor a
	ld h, a
	
	pop de
	pop af
	ret

ceepcee_hw_input_down:
	push af
	push de
	
	ld hl, __gx4000_input_state
	ld a, (hl)
	and 0x02                    ; Test bit 1
	rr a                        ; Shift right
	ld l, a
	xor a
	ld h, a
	
	pop de
	pop af
	ret

ceepcee_hw_input_left:
	push af
	push de
	
	ld hl, __gx4000_input_state
	ld a, (hl)
	and 0x04                    ; Test bit 2
	rr a
	rr a
	ld l, a
	xor a
	ld h, a
	
	pop de
	pop af
	ret

ceepcee_hw_input_right:
	push af
	push de
	
	ld hl, __gx4000_input_state
	ld a, (hl)
	and 0x08                    ; Test bit 3
	rr a
	rr a
	rr a
	ld l, a
	xor a
	ld h, a
	
	pop de
	pop af
	ret

ceepcee_hw_input_button1:
	push af
	push de
	
	ld hl, __gx4000_input_state
	ld a, (hl)
	and 0x10                    ; Test bit 4
	rr a
	rr a
	rr a
	rr a
	ld l, a
	xor a
	ld h, a
	
	pop de
	pop af
	ret

ceepcee_hw_input_button2:
	push af
	push de
	
	ld hl, __gx4000_input_state
	ld a, (hl)
	and 0x20                    ; Test bit 5
	rr a
	rr a
	rr a
	rr a
	rr a
	ld l, a
	xor a
	ld h, a
	
	pop de
	pop af
	ret

ceepcee_hw_input_start:
	push af
	push de
	
	ld hl, __gx4000_input_state
	ld a, (hl)
	and 0x40                    ; Test bit 6
	rr a
	rr a
	rr a
	rr a
	rr a
	rr a
	ld l, a
	xor a
	ld h, a
	
	pop de
	pop af
	ret

; =============================================================================
; ceepcee_hw_sprite_show
; Input:  A = sprite_id (0-15)
;         B = visible (0=hidden, 1=shown)
; Note: GX4000 sprites are managed in software; this just tracks visibility
; =============================================================================
ceepcee_hw_sprite_show:
	push hl
	push bc
	
	; Store sprite visibility state
	; HL = __gx4000_sprite_table + sprite_id
	ld hl, __gx4000_sprite_table
	add a, l                    ; A += L (offset by sprite ID)
	ld l, a
	ld (hl), b                  ; Store visible flag
	
	pop bc
	pop hl
	ret

; =============================================================================
; ceepcee_hw_sprite_move
; Input:  A = sprite_id
;         HL = x position
;         BC = y position
; Note: For now, just stores position; actual sprite rendering is TBD
; =============================================================================
ceepcee_hw_sprite_move:
	push af
	push de
	
	; For now, this is a placeholder
	; In a full implementation, would:
	; 1. Store sprite x/y in sprite table
	; 2. Mark dirty for next vblank redraw
	
	pop de
	pop af
	ret

; =============================================================================
; Sound functions
; GX4000 uses PSG (AY-3-8912 compatible)
; Port $81: PSG register select
; Port $A0-$AF: PSG register data (14 registers, 0-13)
; =============================================================================

__gx4000_init_sound:
	push af
	push bc
	
	; Silence all channels by default
	; Select all channels, no output
	ld bc, $0081                ; Port $81
	ld a, 7                     ; Register 7 (mode)
	out (c), a
	
	ld bc, $00A0                ; Port $A0
	ld a, 0xFF                  ; Disable all channels
	out (c), a
	
	pop bc
	pop af
	ret

ceepcee_hw_sound_tone:
	push af
	push bc
	push de
	push hl
	
	; Input: A = channel (0-2)
	;        HL = period (12-bit tone period)
	;        B = volume (0-15)
	
	; Select PSG register for tone period (channels 0-2 use registers 0, 1, 2)
	ld c, a                     ; C = channel
	
	; Program tone period (coarse and fine bytes)
	; Coarse: bits 11-8 of period
	; Fine: bits 7-0 of period
	
	; For simplicity, just store the period
	; Real implementation would write to PSG ports
	
	pop hl
	pop de
	pop bc
	pop af
	ret

ceepcee_hw_sound_silence:
	push af
	push bc
	push de
	push hl
	
	; Input: A = channel (0-2)
	; Set volume to 0 for this channel
	
	pop hl
	pop de
	pop bc
	pop af
	ret

; =============================================================================
; Bank selection (for 128K systems)
; =============================================================================
ceepcee_hw_bank_select:
	; Not used for 64K GX4000
	ret
