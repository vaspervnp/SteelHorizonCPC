RASM ?= rasm

ENGINE = src/vec3d.asm src/line.asm src/render.asm src/cpc.asm src/gen_tab3d.inc
GAME   = game/tank.asm game/flow.asm game/cockpit.asm game/text.asm game/font.inc

all: build/tank.bin

src/gen_tab3d.inc: tools/gen3d.py tools/prims.py
	python3 tools/gen3d.py

game/font.inc: tools/genfont.py
	python3 tools/genfont.py

build/tank.bin: $(GAME) $(ENGINE)
	@mkdir -p build
	$(RASM) game/tank.asm -I src -I game -o build/tank -s -ec -os build/tank.sym

# the tables on their own, which is what the arithmetic tests assemble
build/vec3d.bin: src/t_entry.asm $(ENGINE)
	@mkdir -p build
	$(RASM) src/t_entry.asm -I src -o build/vec3d -s -ec -os build/vec3d.sym

test: all build/vec3d.bin
	python3 tools/t_tables.py
	python3 tools/t_z80.py
	python3 tools/t_line.py
	python3 tools/t_hit.py
	python3 tools/t_flow.py

play: all
	python3 tools/run_game.py

bench: all
	python3 tools/t_frame.py

clean:
	rm -rf build

.PHONY: all test play bench clean
