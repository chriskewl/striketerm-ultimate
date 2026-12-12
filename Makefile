# StrikeTerm Ultimate build
# Needs petcat and c1541 from the VICE emulator.

BUILD   = build
SRC     = src/striketerm.bas
BASE    = reference/st2014final.d64
PRG     = $(BUILD)/striketerm.prg
DISK    = $(BUILD)/striketerm-ultimate.d64

all: $(DISK)

$(BUILD):
	mkdir -p $(BUILD)

# Tokenize the BASIC source
$(PRG): $(SRC) | $(BUILD)
	petcat -w2 -o $(PRG) -- $(SRC)

# Start from the 2014 release disk, so every module and driver is there,
# then add the freshly built program as "striketerm"
$(DISK): $(PRG) $(BASE)
	cp $(BASE) $(DISK)
	c1541 -attach $(DISK) -write $(PRG) striketerm

clean:
	rm -rf $(BUILD)

.PHONY: all clean
