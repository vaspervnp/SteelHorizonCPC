RASM ?= rasm

ENGINE = src/vec3d.asm src/line.asm src/render.asm src/cpc.asm src/fdc.asm src/ram.asm \
         src/gen_tab3d.inc
GAME   = game/tank.asm game/flow.asm game/cockpit.asm game/text.asm game/font.inc \
         game/world.asm game/enemy.asm game/shots.asm game/hud.asm game/sound.asm \
         game/music.asm game/tune.inc game/hull.inc

all: build/tank.bin

src/gen_tab3d.inc: tools/gen3d.py tools/prims.py
	python3 tools/gen3d.py

game/font.inc: tools/genfont.py
	python3 tools/genfont.py

game/tune.inc: tools/gentune.py
	python3 tools/gentune.py

# the inside of the tank: art/cockpit.aseprite, exported from Aseprite
game/hull.inc: art/cockpit.png tools/mkhull.py
	python3 tools/mkhull.py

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
	python3 tools/t_scene.py
	python3 tools/t_hull.py
	python3 tools/t_play.py
	python3 tools/t_flow.py
	python3 tools/t_disc.py

# a monkey at the controls for ten minutes; it takes a while
soak: all
	python3 tools/t_soak.py

disc: all
	python3 tools/mkdsk.py

tape: all
	python3 tools/mkcdt.py

# the disc and the tape in a second emulator, if Caprice32 is installed
cap32: all
	python3 tools/t_cap32.py

play: all
	python3 tools/run_game.py

# what a frame costs with the machines parked, and what a tick costs with
# them alive
bench: all
	python3 tools/t_frame.py
	python3 tools/t_tick.py

clean:
	rm -rf build

.PHONY: all test soak disc tape cap32 play bench clean
