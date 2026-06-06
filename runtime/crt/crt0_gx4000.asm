; crt0_gx4000.asm
; GX4000 Cartridge Startup Code
; Entry point and initialization for CeePCee on GX4000 handheld

; GX4000/CPC+ cartridge runtime view used by CeePCee
; $0000-$3FFF: Fixed cartridge ROM at boot; ROM mapping may be re-enabled
;               briefly for firmware or legacy ROM-data reads.
; $4000-$7FFF: Normal RAM on CPC+, but this range is also where the ASIC window
;               appears when paged in.
; Default staged payload window: $8000-$BFFF. The wrapper can override the
; copy/jump base with __CEEPCEE_STAGE_EXEC_BASE for relocatable loader work.
; $C000-$FFFF: Normal screen/work RAM in this runtime. Cartridge bank reads
;               temporarily remap the selected ROM bank into this window, then
;               restore RAM visibility.

; CRT entry point (typically at $0000 in cartridge)
	org $0000

crt0_entry:
	; Disable interrupts during initialization
	di
	im 1
	
	; Match the known-good probe cartridge startup exactly.
	ld sp, $BFFE

	; Match known-good cartridge startup timing before port prelude.
	djnz $+0
	djnz $+0

	; Real cartridge bootstrap prelude observed in working ROMs.
	; This establishes PPI/GA/ASIC-adjacent state before display setup.
	ld bc, $F782
	out (c), c
	ld bc, $F400
	out (c), c
	ld bc, $F600
	out (c), c
	ld bc, $EF7F
	out (c), c
	ld bc, $DF00
	out (c), c
	ld bc, $7F88
	out (c), c

	IFDEF __CEEPCEE_CUSTOM_BOOT_ENABLED
	jp ceepcee_boot_entry
	ENDIF

	; Copy the executable payload from its ROM image into RAM, then run from
	; RAM so later calls do not cross back into cartridge code.
	ld hl, stage_exec_rom_start
	ld de, __CEEPCEE_STAGE_EXEC_BASE
	ld bc, stage_exec_rom_end - stage_exec_rom_start
	ldir
	jp __CEEPCEE_STAGE_EXEC_BASE
