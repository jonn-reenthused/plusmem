#!/bin/bash
# assemble_with_runtime.sh
# Assembles generated Z80 code with the runtime library and CRT
#
# Usage: assemble_with_runtime.sh <input.asm> <output.bin> [RUNTIME_PATH]

set -e

INPUT="${1:-}"
OUTPUT="${2:-}"
RUNTIME_PATH="${3:-}"
EXTRA_ASM="${CEEPCEE_EXTRA_ASM:-}"
STAGE_ASM="${CEEPCEE_STAGE_ASM:-}"
ROM_ASM="${CEEPCEE_ROM_ASM:-}"
BOOT_ASM="${CEEPCEE_BOOT_ASM:-}"
STAGE_EXEC_BASE_RAW="${CEEPCEE_STAGE_EXEC_BASE:-\$8000}"
STAGE_PAYLOAD_OUTPUT="${CEEPCEE_STAGE_PAYLOAD_OUTPUT:-}"
SYM_OUTPUT="${OUTPUT%.*}.sym"
RUNTIME_PATH="../runtime"

case "$STAGE_EXEC_BASE_RAW" in
    \$*)
        STAGE_EXEC_BASE_HEX="${STAGE_EXEC_BASE_RAW#\$}"
        ;;
    0x*|0X*)
        STAGE_EXEC_BASE_HEX="${STAGE_EXEC_BASE_RAW#0x}"
        STAGE_EXEC_BASE_HEX="${STAGE_EXEC_BASE_HEX#0X}"
        ;;
    *)
        STAGE_EXEC_BASE_HEX="$STAGE_EXEC_BASE_RAW"
        ;;
esac

if ! [[ "$STAGE_EXEC_BASE_HEX" =~ ^[0-9A-Fa-f]+$ ]]; then
    echo "Error: CEEPCEE_STAGE_EXEC_BASE must be a hexadecimal address (for example \$8000 or 0x8000)"
    exit 1
fi

STAGE_EXEC_BASE_ADDR=$((16#$STAGE_EXEC_BASE_HEX))
printf -v STAGE_EXEC_BASE_ASM '$%04X' "$STAGE_EXEC_BASE_ADDR"

if [ -z "$INPUT" ] || [ -z "$OUTPUT" ]; then
    echo "Usage: $0 <input.asm> <output.bin> [RUNTIME_PATH]"
    exit 1
fi

if [ ! -f "$INPUT" ]; then
    echo "Error: Input file not found: $INPUT"
    exit 1
fi

rm -f "$OUTPUT"

TEMP_DIR=$(mktemp -d)
trap 'rm -rf "$TEMP_DIR"' EXIT

# Try to find runtime library and CRT
if [ -z "$RUNTIME_PATH" ]; then
    DIR=$(dirname "$INPUT")
    
    for candidate in \
        "$DIR/../runtime/libruntime.asm" \
        "$DIR/../runtime/libruntime.asm" \
        "$(pwd)/runtime/libruntime.asm" \
        "./runtime/libruntime.asm"
    do
        if [ -f "$candidate" ]; then
            RUNTIME_PATH="$candidate"
            break
        fi
    done
fi

# Find CRT (startup code) for cartridges
CRT_PATH=""
for candidate in \
    "$(dirname "$RUNTIME_PATH")/crt/crt0_gx4000.asm" \
    "$(dirname "$RUNTIME_PATH")/crt/crt0_64k.asm" \
    "./runtime/crt/crt0_gx4000.asm" \
    "./runtime/crt/crt0_64k.asm"
do
    if [ -f "$candidate" ]; then
        # Use GX4000 by default
        if [[ "$candidate" == *"gx4000"* ]]; then
            CRT_PATH="$candidate"
            break
        elif [ -z "$CRT_PATH" ]; then
            CRT_PATH="$candidate"
        fi
    fi
done

asm_inputs_define_label() {
    local label_pattern="$1"
    shift
    for asm_file in "$@"; do
        if [ -n "$asm_file" ] && [ -f "$asm_file" ] && grep -Eq "$label_pattern" "$asm_file"; then
            return 0
        fi
    done
    return 1
}

asm_or_includes_define_label() {
    local label_pattern="$1"
    shift
    local asm_file
    local include_path
    local include_match

    for asm_file in "$@"; do
        if [ -z "$asm_file" ] || [ ! -f "$asm_file" ]; then
            continue
        fi

        if grep -Eq "$label_pattern" "$asm_file"; then
            return 0
        fi

        while IFS= read -r include_match; do
            include_path=$(printf '%s\n' "$include_match" | sed -E 's/^[[:space:]]*(include|INCLUDE)[[:space:]]+"([^"]+)".*$/\2/')
            if [ -n "$include_path" ] && [ -f "$include_path" ] && grep -Eq "$label_pattern" "$include_path"; then
                return 0
            fi
        done < <(grep -E '^[[:space:]]*(include|INCLUDE)[[:space:]]+"[^"]+"' "$asm_file" || true)
    done

    return 1
}

emit_asm_file() {
    local asm_file="$1"
    local asm_dir
    asm_dir=$(cd "$(dirname "$asm_file")" && pwd)
    ASM_DIR="$asm_dir" perl -pe '
        if (/^(\s*(?:BINARY|INCBIN|include)\s+")([^"]+)(".*)$/i) {
            my ($prefix, $path, $suffix) = ($1, $2, $3);
            if ($path !~ m{^/}) {
                $_ = $prefix . $ENV{ASM_DIR} . "/" . $path . $suffix . "\n";
            }
        }
    ' "$asm_file"
}

normalize_asm_file() {
    local asm_file="$1"
    local normalized_file="$2"
    emit_asm_file "$asm_file" > "$normalized_file"
}

strip_runtime_includes() {
    local asm_file="$1"
    local stripped_file="$2"
    perl -ne 'print unless /^\s*include\s+".*\/runtime\/libruntime\.asm"\s*$/i' "$asm_file" > "$stripped_file"
}

DEFAULT_SPRITES_NEEDED=1
DEFAULT_FONT_NEEDED=1
FORWARDED_FONT_SOURCE=""
FORWARDED_FONT_BANK_ID=""

capture_define_value() {
    local define_name="$1"
    shift
    local asm_file
    local define_value
    for asm_file in "$@"; do
        if [ -z "$asm_file" ] || [ ! -f "$asm_file" ]; then
            continue
        fi
        define_value=$(sed -nE "s/^[[:space:]]*DEFINE[[:space:]]+${define_name}[[:space:]]+([^;[:space:]]+).*$/\1/p" "$asm_file" | head -n 1)
        if [ -n "$define_value" ]; then
            printf '%s' "$define_value"
            return 0
        fi
    done
    return 1
}

for asm_file in $STAGE_ASM $EXTRA_ASM; do
    if [ -n "$asm_file" ] && [ -f "$asm_file" ]; then
        if [ -z "$FORWARDED_FONT_SOURCE" ]; then
            FORWARDED_FONT_SOURCE=$(capture_define_value '__GX4000_DEFAULT_FONT_SOURCE' "$asm_file" || true)
        fi
        if [ -z "$FORWARDED_FONT_BANK_ID" ]; then
            FORWARDED_FONT_BANK_ID=$(capture_define_value '__GX4000_DEFAULT_FONT_BANK_ID' "$asm_file" || true)
        fi
        if grep -Eq '^[[:space:]]*(DEFINE[[:space:]]+__GX4000_DISABLE_DEFAULT_STAGE_SPRITES|__GX4000_DISABLE_DEFAULT_STAGE_SPRITES[[:space:]]*:)' "$asm_file"; then
            DEFAULT_SPRITES_NEEDED=0
        fi
        if grep -Eq '^[[:space:]]*(DEFINE[[:space:]]+__GX4000_DISABLE_DEFAULT_STAGE_FONT|__GX4000_DISABLE_DEFAULT_STAGE_FONT[[:space:]]*:)' "$asm_file"; then
            DEFAULT_FONT_NEEDED=0
        fi
        if asm_or_includes_define_label '^[[:space:]]*(__gx4000_sprite0_pixels|__gx4000_sprite_palette|demo_sheet_frame_000)[[:space:]]*:' "$asm_file"; then
            DEFAULT_SPRITES_NEEDED=0
        fi
        if asm_or_includes_define_label '^[[:space:]]*__gx4000_font_glyphs[[:space:]]*:' "$asm_file"; then
            DEFAULT_FONT_NEEDED=0
        fi
    fi
done

ROM_SCAN_INDEX=0
for rom_file in $ROM_ASM; do
    if [ -n "$rom_file" ] && [ -f "$rom_file" ]; then
        ROM_SCAN_INDEX=$((ROM_SCAN_INDEX + 1))
        TEMP_ROM_SCAN="$TEMP_DIR/rom_scan_${ROM_SCAN_INDEX}.asm"
        normalize_asm_file "$rom_file" "$TEMP_ROM_SCAN"
        if [ -z "$FORWARDED_FONT_SOURCE" ]; then
            FORWARDED_FONT_SOURCE=$(capture_define_value '__GX4000_DEFAULT_FONT_SOURCE' "$TEMP_ROM_SCAN" || true)
        fi
        if [ -z "$FORWARDED_FONT_BANK_ID" ]; then
            FORWARDED_FONT_BANK_ID=$(capture_define_value '__GX4000_DEFAULT_FONT_BANK_ID' "$TEMP_ROM_SCAN" || true)
        fi
        if grep -Eq '^[[:space:]]*(DEFINE[[:space:]]+__GX4000_DISABLE_DEFAULT_STAGE_SPRITES|__GX4000_DISABLE_DEFAULT_STAGE_SPRITES[[:space:]]*:)' "$TEMP_ROM_SCAN"; then
            DEFAULT_SPRITES_NEEDED=0
        fi
        if grep -Eq '^[[:space:]]*(DEFINE[[:space:]]+__GX4000_DISABLE_DEFAULT_STAGE_FONT|__GX4000_DISABLE_DEFAULT_STAGE_FONT[[:space:]]*:)' "$TEMP_ROM_SCAN"; then
            DEFAULT_FONT_NEEDED=0
        fi
        if asm_or_includes_define_label '^[[:space:]]*(__gx4000_sprite0_pixels|__gx4000_sprite_palette|demo_sheet_frame_000)[[:space:]]*:' "$TEMP_ROM_SCAN"; then
            DEFAULT_SPRITES_NEEDED=0
        fi
        if asm_or_includes_define_label '^[[:space:]]*__gx4000_font_glyphs[[:space:]]*:' "$TEMP_ROM_SCAN" || grep -Fq 'gx4000_default_font_assets.asm' "$TEMP_ROM_SCAN"; then
            DEFAULT_FONT_NEEDED=0
        fi
    fi
done

# Find Hardware API
HW_API_PATH=""
for candidate in \
    "$(dirname "$RUNTIME_PATH")/hw/gx4000_api.asm" \
    "$(dirname "$RUNTIME_PATH")/hw/gx4000.asm" \
    "./runtime/hw/gx4000_api.asm"
do
    if [ -f "$candidate" ]; then
        HW_API_PATH="$candidate"
        break
    fi
done

# Optional default asset assembly for runtime data labels referenced by HW API.
# Use the split sprite/font asset files directly so relative include paths do
# not break when the combined temp assembly lives in /tmp.
DEFAULT_SPRITE_ASSET_ASM=""
for candidate in \
    "$(dirname "$RUNTIME_PATH")/hw/gx4000_default_sprite_assets.asm" \
    "./runtime/hw/gx4000_default_sprite_assets.asm"
do
    if [ -f "$candidate" ]; then
        DEFAULT_SPRITE_ASSET_ASM="$candidate"
        break
    fi
done

DEFAULT_FONT_ASSET_ASM=""
for candidate in \
    "$(dirname "$RUNTIME_PATH")/hw/gx4000_default_font_assets.asm" \
    "./runtime/hw/gx4000_default_font_assets.asm"
do
    if [ -f "$candidate" ]; then
        DEFAULT_FONT_ASSET_ASM="$candidate"
        break
    fi
done

# Create temporary assembly files.
TEMP_ASM="$TEMP_DIR/combined.asm"
TEMP_SYM="$TEMP_DIR/combined.sym"

# Preserve compiler-emitted local/arg storage inside the staged payload.
# The cartridge CRT copies that payload into RAM at $8000 before jumping to it,
# so helper-function locals remain writable without forcing them into fixed RAM.
TEMP_GENERATED="$TEMP_DIR/generated_stage.asm"
TEMP_ROM_LINEAR="$TEMP_DIR/rom_linear.asm"
TEMP_LOWRAM_INIT="$TEMP_DIR/generated_lowram_init.asm"
TEMP_LOWRAM_ZERO="$TEMP_DIR/generated_lowram_zero.asm"

extract_lowram_sections() {
    local input_file="$1"
    local stage_file="$2"
    local lowram_init_file="$3"
    local lowram_zero_file="$4"
    awk -v out_stage="$stage_file" -v out_init="$lowram_init_file" -v out_zero="$lowram_zero_file" '
BEGIN {
    in_init = 0
    in_zero = 0
}
{
    if ($0 == "; __ceepcee_lowram_init_begin") {
        in_init = 1
        next
    }
    if ($0 == "; __ceepcee_lowram_init_end") {
        in_init = 0
        next
    }
    if ($0 == "; __ceepcee_lowram_zero_begin") {
        in_zero = 1
        next
    }
    if ($0 == "; __ceepcee_lowram_zero_end") {
        in_zero = 0
        next
    }
    if (in_init) {
        print $0 >> out_init
    } else if (in_zero) {
        print $0 >> out_zero
    } else {
        print $0 >> out_stage
    }
}
' "$input_file"
}

extract_banked_sections() {
    local input_file="$1"
    local nonbank_file="$2"
    local mark_unmarked_file="${3:-}"
    : > "$nonbank_file"
    awk -v out_unbank="$nonbank_file" -v temp_dir="$TEMP_DIR" -v unmarked_file="$mark_unmarked_file" '
function bank_path(bank) {
    return temp_dir "/rom_bank_" bank ".asm"
}
BEGIN {
    bank = ""
}
{
    if ($0 ~ /^; __ceepcee_rom_bank_[0-9]+_begin$/) {
        bank = $0
        sub(/^; __ceepcee_rom_bank_/, "", bank)
        sub(/_begin$/, "", bank)
        next
    }
    if ($0 ~ /^; __ceepcee_rom_bank_[0-9]+_end$/) {
        bank = ""
        next
    }
    if (bank != "") {
        print $0 >> bank_path(bank)
    } else {
        print $0 >> out_unbank
        if (unmarked_file != "" && $0 !~ /^[[:space:]]*($|;)/) {
            print 1 > unmarked_file
        }
    }
}
' "$input_file"
}

TEMP_GENERATED_WITH_LOWRAM="$TEMP_DIR/generated_stage_with_lowram.asm"
extract_banked_sections "$INPUT" "$TEMP_GENERATED_WITH_LOWRAM"

: > "$TEMP_GENERATED"
: > "$TEMP_LOWRAM_INIT"
: > "$TEMP_LOWRAM_ZERO"
extract_lowram_sections "$TEMP_GENERATED_WITH_LOWRAM" "$TEMP_GENERATED" "$TEMP_LOWRAM_INIT" "$TEMP_LOWRAM_ZERO"

RESERVED_CART_BANK_COUNT=0
if [ -s "$TEMP_LOWRAM_INIT" ]; then
    RESERVED_CART_BANK_COUNT=1
fi

TEMP_GENERATED_STRIPPED="$TEMP_DIR/generated_stage_stripped.asm"
strip_runtime_includes "$TEMP_GENERATED" "$TEMP_GENERATED_STRIPPED"
mv "$TEMP_GENERATED_STRIPPED" "$TEMP_GENERATED"

COMPILER_HAS_BANKED_GLOBALS=0
if compgen -G "$TEMP_DIR/rom_bank_*.asm" > /dev/null; then
    COMPILER_HAS_BANKED_GLOBALS=1
fi

: > "$TEMP_ROM_LINEAR"
ROM_HAS_UNMARKED_SENTINEL="$TEMP_DIR/rom_has_unmarked"
rm -f "$ROM_HAS_UNMARKED_SENTINEL"
if [ -n "$ROM_ASM" ]; then
    ROM_INDEX=0
    for rom_file in $ROM_ASM
    do
        if [ ! -f "$rom_file" ]; then
            echo "Error: CEEPCEE_ROM_ASM not found: $rom_file"
            exit 1
        fi
        ROM_INDEX=$((ROM_INDEX + 1))
        TEMP_ROM_SOURCE="$TEMP_DIR/rom_source_${ROM_INDEX}.asm"
        normalize_asm_file "$rom_file" "$TEMP_ROM_SOURCE"
        TEMP_ROM_PART="$TEMP_DIR/$(basename "$rom_file").linear"
        extract_banked_sections "$TEMP_ROM_SOURCE" "$TEMP_ROM_PART" "$ROM_HAS_UNMARKED_SENTINEL"
        cat "$TEMP_ROM_PART" >> "$TEMP_ROM_LINEAR"
        echo "" >> "$TEMP_ROM_LINEAR"
    done
fi

if [ "$COMPILER_HAS_BANKED_GLOBALS" -eq 1 ] && [ -f "$ROM_HAS_UNMARKED_SENTINEL" ]; then
    echo "Error: unmarked CEEPCEE_ROM_ASM content cannot be combined with compiler-emitted #pragma BANK globals"
    exit 1
fi

# Combine CRT + RAM-resident executable payload + ROM assets
{
    printf '__CEEPCEE_STAGE_EXEC_BASE EQU %s\n\n' "$STAGE_EXEC_BASE_ASM"
    printf '__CEEPCEE_CART_BANK_BASE_ID EQU %s\n\n' "$RESERVED_CART_BANK_COUNT"

    if [ -n "$FORWARDED_FONT_SOURCE" ]; then
        printf '    DEFINE __CEEPCEE_FORWARDED_DEFAULT_FONT_SOURCE %s\n' "$FORWARDED_FONT_SOURCE"
    fi
    if [ -n "$FORWARDED_FONT_BANK_ID" ]; then
        printf '    DEFINE __CEEPCEE_FORWARDED_DEFAULT_FONT_BANK_ID %s\n' "$FORWARDED_FONT_BANK_ID"
    fi
    if [ -n "$FORWARDED_FONT_SOURCE" ] || [ -n "$FORWARDED_FONT_BANK_ID" ]; then
        echo ""
    fi

    if [ -n "$CRT_PATH" ] && [ -f "$CRT_PATH" ]; then
        echo "; CRT Startup:"
        emit_asm_file "$CRT_PATH"
        echo ""
    fi

    if [ -n "$BOOT_ASM" ]; then
        echo '    DEFINE __CEEPCEE_CUSTOM_BOOT_ENABLED 1'
        echo ""
        echo "; Fixed-ROM boot assembly:"
        for boot_file in $BOOT_ASM
        do
            if [ ! -f "$boot_file" ]; then
                echo "Error: CEEPCEE_BOOT_ASM not found: $boot_file"
                exit 1
            fi
            emit_asm_file "$boot_file"
            echo ""
        done
    fi

    cat <<'EOF'
; RAM-resident executable payload
stage_exec_rom_start:
    disp __CEEPCEE_STAGE_EXEC_BASE
stage_exec_start:
    ld bc, ceepcee_lowram_init_size
    ld a, b
    or c
    jr z, .lowram_cleared
    ld ($A4F8), bc
    ld hl, ceepcee_lowram_init_src_start
    ld de, ceepcee_lowram_init_start
.lowram_init_copy_loop:
    ld a, ceepcee_lowram_init_bank_id
    add a, $80
    ld b, $DF
    ld c, a
    out (c), c
    ld bc, $7F84
    out (c), c
    ld a, (hl)
    push af
    ld bc, $7F8C
    out (c), c
    pop af
    ld (de), a
    inc hl
    inc de
    ld bc, ($A4F8)
    dec bc
    ld ($A4F8), bc
    ld a, b
    or c
    jr nz, .lowram_init_copy_loop
.lowram_cleared:
    ld bc, ceepcee_lowram_zero_size
    ld a, b
    or c
    jr z, .lowram_zero_cleared
    xor a
    ld hl, ceepcee_lowram_zero_start
    ld (hl), a
    dec bc
    ld a, b
    or c
    jr z, .lowram_zero_cleared
    ld d, h
    ld e, l
    inc de
    ldir
.lowram_zero_cleared:

    ld hl, __gx4000_stage_unlock_sequence
    ld b, $BC
    ld e, 17
.stage_unlock_loop:
    ld a, (hl)
    out (c), a
    inc hl
    dec e
    jr nz, .stage_unlock_loop

    ld hl, $C000
    ld de, $C001
    ld (hl), $00
    ld bc, $3FFF
    ldir

    ld hl, __gx4000_stage_boot_palette
    ld b, $7F
    ld e, 17
    ld a, 17
.stage_pal_loop:
    sub e
    ld c, a
    out (c), c
    ld a, (hl)
    or $40
    out (c), a
    inc hl
    dec e
    jr nz, .stage_pal_loop

    ld bc, $7F8C
    out (c), c

    ld hl, __gx4000_stage_crtc_vals
    ld bc, $BC00
.stage_crtc_loop:
    out (c), c
    inc b
    ld a, (hl)
    out (c), a
    dec b
    inc hl
    inc c
    ld a, c
    cp 14
    jr nz, .stage_crtc_loop

    ld bc, $7F10
    out (c), c
    ld bc, $7F54
    out (c), c
    ld bc, $7F10
    out (c), c
    ld bc, $7F5A
    out (c), c
    di
    jp main

__gx4000_stage_unlock_sequence:
    defb $FF,$00,$FF,$77,$B3,$51,$A8,$D4,$62,$39,$9C,$46,$2B,$15,$8A,$CD,$EE

__gx4000_stage_boot_palette:
    defb $14,$13,$03,$04,$05,$06,$07,$08,$09
    defb $0A,$0B,$0C,$0D,$0E,$0F,$00,$14

__gx4000_stage_crtc_vals:
    defb $3F,46,49,$86,$26,0,24,31,0,7,0,0,$3C,$C4

EOF

    echo "; Generated code:"
    cat "$TEMP_GENERATED"
    echo ""

    if [ -n "$STAGE_ASM" ]; then
        echo "; Stage asset/data assembly:"
        for stage_file in $STAGE_ASM
        do
            if [ ! -f "$stage_file" ]; then
                echo "Error: CEEPCEE_STAGE_ASM not found: $stage_file"
                exit 1
            fi
            emit_asm_file "$stage_file"
            echo ""
        done
    fi

    if [ -n "$EXTRA_ASM" ]; then
        echo "; Extra asset/data assembly:"
        for extra_file in $EXTRA_ASM
        do
            if [ ! -f "$extra_file" ]; then
                echo "Error: CEEPCEE_EXTRA_ASM not found: $extra_file"
                exit 1
            fi
            emit_asm_file "$extra_file"
            echo ""
        done
    elif [ "$DEFAULT_FONT_NEEDED" -eq 1 ]; then
        if [ "$DEFAULT_FONT_NEEDED" -eq 1 ] && [ -n "$DEFAULT_FONT_ASSET_ASM" ] && [ -f "$DEFAULT_FONT_ASSET_ASM" ]; then
            echo "; Default font asset/data assembly:"
            emit_asm_file "$DEFAULT_FONT_ASSET_ASM"
            echo ""
        fi
    fi
    
    if [ -n "$HW_API_PATH" ] && [ -f "$HW_API_PATH" ]; then
        if [ "$DEFAULT_SPRITES_NEEDED" -eq 1 ]; then
            echo '    DEFINE __GX4000_DISABLE_DEFAULT_STAGE_SPRITES 1'
            echo ""
        fi
        echo "; Hardware API:"
        emit_asm_file "$HW_API_PATH"
        echo ""
    fi
    
    if [ -n "$RUNTIME_PATH" ] && [ -f "$RUNTIME_PATH" ]; then
        echo "; Runtime library:"
        emit_asm_file "$RUNTIME_PATH"
    else
        echo "; WARNING: Runtime library not found!"
        echo "; Expected at: $RUNTIME_PATH"
    fi

    echo ""
    echo "stage_exec_end:"
    echo "        ent"
    echo "stage_exec_rom_end:"
    echo ""

    echo "; Low RAM zero-initialized storage aliases"
    if [ -s "$TEMP_LOWRAM_INIT" ]; then
        echo 'ceepcee_lowram_init_bank_id: equ 1'
        echo 'ceepcee_lowram_init_start: equ $4000'
        echo 'ceepcee_lowram_init_size: equ ceepcee_lowram_init_src_end - ceepcee_lowram_init_src_start'
        echo 'ceepcee_lowram_init_end: equ ceepcee_lowram_init_start + ceepcee_lowram_init_size'
    else
        echo 'ceepcee_lowram_init_bank_id: equ 1'
        echo 'ceepcee_lowram_init_start: equ $4000'
        echo 'ceepcee_lowram_init_src_start: equ $C000'
        echo 'ceepcee_lowram_init_src_end: equ ceepcee_lowram_init_src_start'
        echo 'ceepcee_lowram_init_size: equ 0'
        echo 'ceepcee_lowram_init_end: equ ceepcee_lowram_init_start'
    fi
    echo 'ceepcee_lowram_zero_start: equ ceepcee_lowram_init_end'
    if [ -s "$TEMP_LOWRAM_ZERO" ]; then
        cat "$TEMP_LOWRAM_ZERO"
    else
        echo 'ceepcee_lowram_zero_size: equ 0'
        echo 'ceepcee_lowram_zero_end: equ ceepcee_lowram_zero_start'
    fi
    echo ""

    if [ -s "$TEMP_ROM_LINEAR" ]; then
        echo "; Cartridge ROM linear assembly:"
        emit_asm_file "$TEMP_ROM_LINEAR"
        echo ""
    fi

    if [ -s "$TEMP_LOWRAM_INIT" ]; then
        echo '; Cartridge ROM bank 1 reserved low-RAM init data'
        echo '        defs $4000 - $, $FF'
        echo '        disp $C000'
        echo 'ceepcee_lowram_init_src_start:'
        cat "$TEMP_LOWRAM_INIT"
        echo 'ceepcee_lowram_init_src_end:'
        echo '        ent'
        echo ""
    fi

    for bank_file in "$TEMP_DIR"/rom_bank_*.asm
    do
        if [ ! -f "$bank_file" ]; then
            continue
        fi
        bank_number=$(basename "$bank_file" .asm)
        bank_number=${bank_number#rom_bank_}
        physical_bank_number=$((bank_number + RESERVED_CART_BANK_COUNT))
        bank_offset=$((physical_bank_number * 0x4000))
        printf '; Cartridge ROM bank %s data\n' "$bank_number"
        printf '        defs $%04X - $, $FF\n' "$bank_offset"
        echo '        disp $C000'
        emit_asm_file "$bank_file"
        echo '        ent'
        echo ""
    done

} > "$TEMP_ASM"

# Assemble the combined file
command -v sjasmplus >/dev/null || {
    echo "ERROR: sjasmplus not found"
    exit 1
}

# Debugging output to capture the exact assembler command
set -x

if ! sjasmplus --fullpath --raw="$OUTPUT" --sld=main.sld --sym="$TEMP_SYM" "$TEMP_ASM"; then
    rm -f "$OUTPUT"
    exit 1
fi

cp "$TEMP_SYM" "$SYM_OUTPUT"

STAGE_EXEC_END_HEX=$(awk '$1 == "stage_exec_end:" && $2 == "EQU" { print substr($3, 3); exit }' "$TEMP_SYM")
if [ -z "$STAGE_EXEC_END_HEX" ]; then
    echo "Error: Unable to determine staged payload end address"
    rm -f "$OUTPUT"
    exit 1
fi

STAGE_EXEC_END_ADDR=$((16#$STAGE_EXEC_END_HEX))

if [ -n "$STAGE_PAYLOAD_OUTPUT" ]; then
    STAGE_EXEC_ROM_START_HEX=$(awk '$1 == "stage_exec_rom_start:" && $2 == "EQU" { print substr($3, 3); exit }' "$TEMP_SYM")
    if [ -z "$STAGE_EXEC_ROM_START_HEX" ]; then
        echo "Error: Unable to determine staged payload ROM start address"
        rm -f "$OUTPUT"
        exit 1
    fi

    STAGE_EXEC_ROM_START_ADDR=$((16#$STAGE_EXEC_ROM_START_HEX))
    STAGE_EXEC_ROM_SIZE=$((STAGE_EXEC_END_ADDR - STAGE_EXEC_BASE_ADDR))
    if [ "$STAGE_EXEC_ROM_SIZE" -lt 0 ]; then
        echo "Error: Computed staged payload size is negative"
        rm -f "$OUTPUT"
        exit 1
    fi

    if [ "$STAGE_EXEC_ROM_SIZE" -gt 0 ]; then
        dd if="$OUTPUT" of="$STAGE_PAYLOAD_OUTPUT" bs=1 skip="$STAGE_EXEC_ROM_START_ADDR" count="$STAGE_EXEC_ROM_SIZE" status=none
    else
        : > "$STAGE_PAYLOAD_OUTPUT"
    fi
fi
STAGE_EXEC_LIMIT=$((STAGE_EXEC_BASE_ADDR + 0x4000))
if [ "$STAGE_EXEC_END_ADDR" -gt "$STAGE_EXEC_LIMIT" ]; then
    OVERFLOW_BYTES=$((STAGE_EXEC_END_ADDR - STAGE_EXEC_LIMIT))
    printf 'Error: staged payload exceeds stage window ending at $%04X by %d bytes (stage_exec_end=$%04X, stage_base=%s)\n' "$((STAGE_EXEC_LIMIT - 1))" "$OVERFLOW_BYTES" "$STAGE_EXEC_END_ADDR" "$STAGE_EXEC_BASE_ASM"
    rm -f "$OUTPUT"
    exit 1
fi
