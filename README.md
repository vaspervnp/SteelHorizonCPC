# Steel Horizon

A 3D tank battle for the Amstrad CPC, in wireframe, written in Z80.

You command the last armoured unit on a dead world.  Machine columns cross
the plain sector by sector.  You hold the line, you take what you can from
the wrecks, and you spend it on the only thing that matters: getting out of
the next sector alive.

![Steel Horizon](docs/steel-horizon.png)

```
make            # the tables, the fonts, build/tank.bin
make disc       # build/steel.dsk: put it in a CPC and type RUN"DISC
make play       # a few seconds of sector one in a headless CPC, as a sheet
make bench      # where a frame's microseconds actually go
make test       # the arithmetic, the picture, the rules, the disc
make soak       # a monkey at the controls: every sector, then ten minutes
```

`build/steel.dsk` is a plain DATA-format disc with the game and a one-line
loader on it.  The binary itself, `build/tank.bin`, loads at `&2000` and is
entered there.  It takes over the machine: mode 0, both ROMs paged out, so
all 64K is RAM and the timing is ours.

```
    left / right      turn                    the stick does all of this
    up / down         drive, reverse          as well, and its button fires
    space             fire
    P                 pause
    ESC               give the sector up
```

Nine sectors, five kinds of machine that behave differently from each other,
four kinds of orders, and a base between sectors where the salvage you took
is the money you spend.  The whole design is in
[docs/design.md](docs/design.md); what was done to get here, with what each
piece bought, and what is still worth doing, is in [plan.md](plan.md).

## How it is built

Nothing in the frame computes a sine.  A world of boxes, ramps, columns and
slabs, each standing on a cell and facing one of 64 headings, holds far fewer
distinct numbers than it looks, and all of them fit in **4096 bytes of
table**.  A frame is one rotation per object and then additions.

| table | size | what it holds |
| --- | --- | --- |
| `SC` | 256 B | cos and sin of all 64 headings, scaled by **255** |
| `RSC` | 2048 B | radius times cos and sin -- **one page per radius 1..8** |
| `NRM` `RCPF` `RCPS` | 768 B | the perspective divide, without dividing |
| `QSQL`/`QSQH` | 1024 B | quarter squares, for the one multiply there is |

Three of those are worth a paragraph.

**`SC` is scaled by 255, not 256.**  The multiply takes an unsigned byte, and
`cos(0)*256` is the one value in the table that would not fit in one.
Scaling the lot by 255/256 shrinks the world by four parts in a thousand --
a change of focal length nobody can see -- and buys a rotation with no
special case in it anywhere.

**`RSC` is one page per radius.**  Page = radius, offset = heading times
four.  No index arithmetic: `ld h,RSC/256 : add a,r`.  A rectangular
footprint is `+-A +-B` where both basis vectors are entries of `RSC`, one
read swapped and negated.  A regular n-gon footprint is the same page read at
a phase offset, which means a six-sided column costs the same per corner as a
crate.  Neither needs a multiply.

**The reciprocal is normalised, not indexed by depth.**  `NRM[z>>8]` says how
far to shift `z` to bring it into 256..511; the low byte of the result is the
index, and the mantissa is `256+f`, nine bits out of one byte with the
leading one implied.  So `x*FOCAL/z` is `(x<<8)` plus a single multiply and a
shift, and one 256-entry table serves every depth out to the horizon.  The
shift is never less than nine, so the low byte of the product is dropped
first and the rounding is the carry out of the last shift: sixteen bits all
the way, and bit for bit the answer the 24-bit sum gave.

The same tables do the rest of the game.  The tank's step along its heading
is one read of `RSC`.  So is a shell's flight, a machine's step, the point
eight cells away where one comes in, and the spacing of the posts in the
fence.  Which way a machine should turn to face you is the sign of a cross
product of two bytes.

## What a frame costs

Measured on a 4MHz CPC in mode 0, not estimated.  `tools/t_frame.py` times
three fixed scenes: open ground at the start of a sector; the middle of the
field, looking across its cover; and three machines parked in front of the
gun, one of them close.

| microseconds | open ground | the field | three machines |
| --- | --- | --- | --- |
| reading the keys and the stick | 368 | 377 | 368 |
| the game: every tick the last frame took | 495 | 1061 | 1573 |
| the mountains | 1239 | 1254 | 1212 |
| the world, into a list of lines | 4441 | 19004 | 35498 |
| the fence | 179 | 188 | 179 |
| clearing what was drawn | 2017 | 7851 | 10466 |
| drawing the list | 1608 | 10905 | 12576 |
| sights, panel, scanner | 1675 | 1699 | 2970 |
| **work in a frame** | **12083** | **42400** | **64903** |
| **frames a second** | **50** | **23.6** | **15.4** |

Open ground is twelve milliseconds of work and then a wait: it is held to the
display's fifty.

Where this started, the open-ground frame was 80415 and the three machines
were 179702: 12.4 and 5.6 frames a second.  (The ground is not quite the
same ground -- each sector now scatters its own cover, and there is a fence
and a skyline that were not there -- but the machines are the same
machines.)  What got it from there to here, largest first:

**The frame is not held to the display.**  A frame used to finish, wait for
the flyback, and swap buffers, so the rate could only be fifty over a whole
number: 41 milliseconds of work became 60.  Now the picture is worked out as
a list of lines, which touches no screen memory, while the last one is still
waiting to be shown; only the drawing waits for the buffer, and by then it
has usually stopped having to.  The game itself runs on the interrupt, not
on the frame: however long a frame took, that many fiftieths of a second are
played before the next.  A slow frame costs smoothness and never speed.

**A box is four corners and two heights.**  The depth's reciprocal and the
screen column belong to a corner of the footprint, not to a vertex, so both
are worked out once and every vertex standing on that corner pays for one
divide, its own row.

**Lines are drawn a byte at a time.**  A mode 0 byte is a left pixel and a
right one; the loops are unrolled by that pair and the pen is patched into
them when it changes, so no pixel works out which half of the byte it is in.
A line that is exactly upright -- every vertical edge, since the camera only
yaws -- has a loop of its own with no error term: 10 microseconds a pixel
where it was 30.

**What is behind is not drawn.**  The camera only yaws, so a wall is seen
from outside exactly when two of its corners come out in a known order
across the screen: one sixteen-bit compare of two columns that were worked
out anyway.  An edge is drawn if either face it belongs to is seen.  A box
loses three edges in twelve, and stops being a thicket.

**Scenery is turned without multiplying.**  Cover stands on whole cells, and
a small number times a cosine is a table that is made once a heading.  The
camera's own place is turned once a frame by the same matrix and taken off.

**Only what was drawn is cleared**, a character row at a time: each row
remembers the span of columns anything was drawn in.  The horizon never
moves, so it is never redrawn -- the one line it is on is cleared to the
horizon's own colour.  The panel is not cleared at all: each buffer
remembers the figures it is showing and is touched only when they change.

Two decisions from before all that still do a good deal of the work.  You
are looking out of the tank through a **slit 96 by 120**, a little over a
third of the screen, and everything round it is hull, drawn once.  And
objects are **culled before they are rotated, not after**.

## What is checked, and how

Every number in here was checked against a headless CPC rather than by eye.

`tools/t_tables.py` lays the generated include down the way the assembler
would and checks the quarter squares exhaustively, `SC` and `RSC` against
`math.cos`, the page alignment the code depends on, and the whole integer
pipeline against double-precision float over twelve thousand on-screen
vertices: median 0.35 px, worst 1.10.

`tools/t_z80.py` runs the actual Z80 against the same arithmetic written out
in Python and requires them to agree **byte for byte**.  `t_line.py` draws
random lines and compares every pixel with Bresenham.

`tools/t_scene.py` checks the picture itself.  It stands the player at
twenty spots, lets the Z80 draw the frame, and compares what is lit in the
slit with a float renderer that culls, cuts at the near plane, hides and
clips the obvious way: every lit pixel must lie on an edge that should be
there, and every edge that should be there must be lit.  Then it photographs
a still scene at forty odd moments, which must all be the same picture --
the buffers are swapped by an interrupt while the next frame is already
being worked out, and this is what says nothing is ever shown half drawn.

`tools/t_play.py` plays the rules, three dozen of them, one at a time: a
shell reaches a tank and is paid for; cover stops a shell, theirs as well; a
Drone rams and nobody is paid; a Scout goes round you; the Dreadnought's
front plate rings and its back does not; three seconds are three seconds
whatever was drawn.  `t_flow.py` walks title, briefing, sector, debrief and
base; `t_disc.py` puts the disc in a 6128 and types `RUN"DISC`; `t_soak.py`
leaves a monkey at the controls for a minute in every sector and then ten
minutes of the whole game, and checks the machine is still the game.

That is what caught the real bugs.  From before: an `add a,a` that
overflowed on screen row 199, an `add hl,de` that ate the carry picking a
pixel mask, a clamp that compared signed positions with an unsigned
subtract.  And since: an interrupt handler that did not save the flags, so
that once in a while a compare and its jump disagreed and the keyboard scan
ran on over the font; an assembler that does its sums in floating point, so
that `68/8` was 8.5 and the horizon was put back one row too low; and a
program that could not be started below `&4000` by jumping to it, because
the firmware's ROM is in the way until it is paged out.

## Layout

```
src/vec3d.asm      the transform: rotate, footprint, project
src/line.asm       line drawing for mode 0, the clipper, the display list
src/render.asm     an object list into a list of lines
src/cpc.asm        the machine: screen, clear, keys, clock, buffer swap
src/ram.asm        scratch below the program, kept out of the binary
game/tank.asm      the frame, the tick, the player
game/world.asm     the ground: cover, the map of it, the fence, the skyline
game/enemy.asm     the machines, and how each kind behaves
game/shots.asm     shells in flight
game/hud.asm       sights, panel, scanner
game/sound.asm     the AY: engine, gun, warning, blast
game/flow.asm      the title, the briefing, the base, the endings
game/cockpit.asm   the hull you are sitting inside
game/text.asm      two faces: a panel font, and a stroke font for the title
tools/gen3d.py     writes src/gen_tab3d.inc
tools/prims.py     the primitive catalogue: footprints, heights, edges, faces
tools/genfont.py   writes game/font.inc
tools/mkdsk.py     writes build/steel.dsk
tools/harness.py   builds, boots a headless CPC and gets into a sector
```

The tables and the primitive catalogue began in
[Vector3DCPC](../Vector3DCPC); this repository carries the copy the game is
built against, and has since moved on from it.

Needs [rasm](https://github.com/EdouardBERGE/rasm) to assemble.  The tests
want a headless CPC with `run_us()`; without one, `make` still builds.
