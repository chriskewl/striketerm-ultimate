# StrikeTerm Ultimate build
# Needs petcat and c1541 from the VICE emulator, and Python 3.
# Disks are D81 (1581 format).

BUILD   = build
SRC     = src/striketerm.bas
PRG     = $(BUILD)/striketerm.prg
DISK    = $(BUILD)/striketerm-ultimate.d81
BLITZ   = reference/blitz compiler.prg

all: $(DISK)

$(BUILD):
	mkdir -p $(BUILD)

# Tokenize the BASIC source
$(PRG): $(SRC) | $(BUILD)
	petcat -w2 -o $(PRG) -- $(SRC)

# Dev disk: new build, the Blitz! compiler, then every module
$(DISK): $(PRG) modules/manifest.csv tools/mkdisk.sh tools/fixnames.py
	sh tools/mkdisk.sh $(DISK) $(PRG) striketerm "$(BLITZ)" "blitz compiler"
	python3 tools/fixnames.py $(DISK)

clean:
	rm -rf $(BUILD)

.PHONY: all clean
