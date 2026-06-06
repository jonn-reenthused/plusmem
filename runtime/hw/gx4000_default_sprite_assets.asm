; gx4000_default_sprite_assets.asm
; Default sprite asset data used by gx4000_api.asm when no imported sprite assets are provided.

; Simple CPC+ hardware sprite data: 16x16 pixels, 4bpp / 16 indices.
; Index 0 is transparent; indices 1..15 are visible sprite colors.
__gx4000_sprite0_pixels:
	defb $01,$02,$03,$04,$05,$06,$07,$08,$09,$0A,$0B,$0C,$0D,$0E,$0F,$01
	defb $01,$02,$03,$04,$05,$06,$07,$08,$09,$0A,$0B,$0C,$0D,$0E,$0F,$01
	defb $01,$02,$03,$04,$05,$06,$07,$08,$09,$0A,$0B,$0C,$0D,$0E,$0F,$01
	defb $01,$02,$03,$04,$05,$06,$07,$08,$09,$0A,$0B,$0C,$0D,$0E,$0F,$01
	defb $01,$02,$03,$04,$05,$06,$07,$08,$09,$0A,$0B,$0C,$0D,$0E,$0F,$01
	defb $01,$02,$03,$04,$05,$06,$07,$08,$09,$0A,$0B,$0C,$0D,$0E,$0F,$01
	defb $01,$02,$03,$04,$05,$06,$07,$08,$09,$0A,$0B,$0C,$0D,$0E,$0F,$01
	defb $01,$02,$03,$04,$05,$06,$07,$08,$09,$0A,$0B,$0C,$0D,$0E,$0F,$01
	defb $01,$02,$03,$04,$05,$06,$07,$08,$09,$0A,$0B,$0C,$0D,$0E,$0F,$01
	defb $01,$02,$03,$04,$05,$06,$07,$08,$09,$0A,$0B,$0C,$0D,$0E,$0F,$01
	defb $01,$02,$03,$04,$05,$06,$07,$08,$09,$0A,$0B,$0C,$0D,$0E,$0F,$01
	defb $01,$02,$03,$04,$05,$06,$07,$08,$09,$0A,$0B,$0C,$0D,$0E,$0F,$01
	defb $01,$02,$03,$04,$05,$06,$07,$08,$09,$0A,$0B,$0C,$0D,$0E,$0F,$01
	defb $01,$02,$03,$04,$05,$06,$07,$08,$09,$0A,$0B,$0C,$0D,$0E,$0F,$01
	defb $01,$02,$03,$04,$05,$06,$07,$08,$09,$0A,$0B,$0C,$0D,$0E,$0F,$01
	defb $01,$02,$03,$04,$05,$06,$07,$08,$09,$0A,$0B,$0C,$0D,$0E,$0F,$01

; Visible sprite palette entries for indices 1..15 (xGRB format).
; Together with transparent index 0, CPC+ sprites use 16 total color indices.
__gx4000_sprite_palette:
	defw $0111,$0222,$0333,$0444,$0555,$0666,$0777,$0888
	defw $0999,$0AAA,$0BBB,$0CCC,$0DDD,$0EEE,$0FFF

; Fallback demo sheet symbols used by __gx4000_anim_step.
demo_sheet_frame_width: equ 16
demo_sheet_frame_height: equ 16
demo_sheet_frame_count: equ 4
demo_sheet_palette: equ __gx4000_sprite_palette

demo_sheet_frame_000: equ __gx4000_sprite0_pixels
demo_sheet_frame_001: equ __gx4000_sprite0_pixels
demo_sheet_frame_002: equ __gx4000_sprite0_pixels
demo_sheet_frame_003: equ __gx4000_sprite0_pixels
