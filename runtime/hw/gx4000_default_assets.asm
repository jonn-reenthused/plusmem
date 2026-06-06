; gx4000_default_assets.asm
; Legacy compatibility wrapper around the split default sprite/font asset files.
; Keep this file as a stable include target for older manual assembly flows, but
; treat gx4000_default_sprite_assets.asm and gx4000_default_font_assets.asm as
; the single sources of truth.

	include "gx4000_default_sprite_assets.asm"
	include "gx4000_default_font_assets.asm"
