ASM     = nasm
ASMFLAGS = -f bin
SRC     = game.asm
OUT     = game.com
DOSBOX  = dosbox

.PHONY: all run clean

all: $(OUT)

$(OUT): $(SRC)
	$(ASM) $(ASMFLAGS) $< -o $@

run: $(OUT)
	$(DOSBOX) $(OUT)

clean:
	rm -f $(OUT)
