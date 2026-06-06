ROOT ?= ../..
ASSEMBLER ?= $(ROOT)/scripts/assemble_with_runtime.sh
PACKER ?= $(ROOT)/scripts/rom_packer.sh

.PHONY: all clean run

all: plusmem.cpr
	@echo ""
	@echo "✓ Cartridge image ready: plusmem.cpr"
	@echo ""

plusmem.bin: plusmem.asm
	@command -v sjasmplus >/dev/null || { \
		echo "ERROR: sjasmplus assembler not found"; \
		echo "Install with: brew install sjasmplus"; \
		exit 1; \
	}
	CEEPCEE_EXTRA_ASM= CEEPCEE_STAGE_ASM= $(ASSEMBLER) $< $@
	@echo "✓ Assembled: $@"

plusmem.cpr: plusmem.bin | $(PACKER)
	$(PACKER) $< $@
	@echo "✓ Packaged: $@"

$(PACKER):
	@echo "ERROR: ROM packer not found: $(PACKER)"
	@exit 1

run: plusmem.cpr
	@echo "Cartridge image ready: plusmem.cpr"

clean:
	rm -f plusmem.bin plusmem.cpr plusmem.sld plusmem.sym