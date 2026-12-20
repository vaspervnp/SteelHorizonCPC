# Steel Horizon

A 3D tank battle for the Amstrad CPC, in wireframe, written in Z80.

You command the last armoured unit on a dead world.  Machine columns cross
the plain sector by sector.  You hold the line, you take what you can from
the wrecks, and you spend it on the only thing that matters: getting out of
the next sector alive.

![Steel Horizon](docs/steel-horizon.png)

```
make            # the tables, the fonts, build/tank.bin
make play       # run it in a headless CPC and save frames
make bench      # where a frame's microseconds actually go
make test       # the arithmetic, the line routine, a shell against a tank
```

`build/tank.bin` loads at `&4000` and is entered there.  It takes over the
machine: mode 0, interrupts off, both ROMs paged out, so all 64K is RAM and
the timing is ours.

```
    left / right      turn
    up / down         drive, reverse
    space             fire
```

Nine sectors, five kinds of machine, a base between sectors where the
salvage you took is the money you spend.  The whole design is in
[docs/design.md](docs/design.md), and what is still missing from it -- with
what each piece would cost -- is in [plan.md](plan.md).

## How it is built

Nothing in the frame computes a sine.  A world of boxes, ramps, columns and
slabs, each standing on a cell and facing one of 64 headings, holds far fewer
distinct numbers than it looks, and all of them fit in **4192 bytes of
table**.  A frame is one rotation per object and then additions.

| table | size | what it holds |
| --- | --- | --- |
| `SC` | 256 B | cos and sin of all 64 headings, scaled by **255** |
| `RSC` | 2048 B | radius times cos and sin -- **one page per radius 1..8** |
| `NRM` `RCPF` `RCPS` | 768 B | the perspective divide, without dividing |
| `RND` | 96 B | `1 << (s-1)` as 24 bits, so a shift can round to nearest |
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
shift, and one 256-entry table serves every depth out to the horizon.

The same table does the rest of the game.  The tank's step along its heading
is one read of `RSC`.  So is a shell's flight, and the point eight cells away
where a machine comes in.  Which way a machine should turn to face you is the
sign of a cross product of two bytes.

## What a frame costs

Measured on a 4MHz CPC in mode 0, not estimated.  `tools/t_frame.py` times
two fixed scenes so that two builds can be compared figure for figure: a
**quiet** one, the opening frames of sector one before anything has come in,
and a **busy** one, three machines parked in view with one of them close.

| | quiet | busy |
| --- | --- | --- |
| reading the keys | 294 | 294 |
| the player | 59 | 59 |
| the machines, hunting and firing | 220 | 220 |
| the shells | 115 | 115 |
| the sound | 435 | 435 |
| clearing what was drawn | 13960 | 15778 |
| the world | 37687 | **132723** |
| the panel | 12508 | 12954 |
| waiting for the flyback | 15012 | 16999 |
| **a whole frame** | **80415, so 12.4 a second** | **179702, so 5.6** |

Both of those are worth saying out loud, because the second is less than half
the first and it arrives exactly when the player most wants the first.
Drawing three solids close up is 95 milliseconds; nothing else in the table
moves at all.

What does not move is the point.  All of the game -- machines hunting,
turning, firing, shells flying and striking, the scoring, the sound -- costs
**about one millisecond** whether the sector is empty or full, because every
heading it needs is a read of `RSC` and every bearing is the sign of one byte
multiply.  The frame is drawing, and nothing else.

Two decisions took the quiet frame from 9.7 frames a second to 12.4, and
neither was a clever instruction.

You are looking out of the tank through a **slit 96 by 120**, three fifths of
the screen each way and a little over a third of its area.  Everything round
it is hull, drawn once into each of the two buffers when a sector begins and
never touched again, so the frame only ever clears and redraws what can
actually change.

And objects are **culled by distance before they are rotated, not after**.  A
box test costs twenty microseconds and the rotation costs a thousand, and
most of a sector is out of sight most of the time.

Neither of those helps the busy frame much, which is the honest reading of
the table: what is left to win is in the drawing itself, and
[plan.md](plan.md) says where.

## What is checked, and how

Every number in here was checked against a headless CPC rather than by eye.

`tools/t_tables.py` lays the generated include down the way the assembler
would -- a flat image plus label offsets, honouring every `align` -- and
checks the quarter squares exhaustively, `SC` and `RSC` against `math.cos`,
the page alignment the code depends on, and the whole integer pipeline
against double-precision float over twelve thousand on-screen vertices:
median 0.35 px, worst 1.10.

`tools/t_z80.py` then runs the actual Z80 against the same arithmetic written
out in Python and requires them to agree **byte for byte**, not within a
tolerance, reading the tables back out of the emulator's own memory.
`t_line.py` checks every pixel the line routine lights, `t_hit.py` puts a
machine in front of the gun and fires, and `t_flow.py` walks the title, a
briefing, a sector, the debrief and the base.

That is what caught the real bugs: an `add a,a` that overflowed on screen row
199, an `add hl,de` that ate the carry picking a pixel mask, and a clamp that
compared signed positions with an unsigned subtract and teleported the player
into the corner of the battlefield.

## Layout

```
src/vec3d.asm      the transform: rotate, footprint, project
src/line.asm       clipped line drawing for mode 0
src/render.asm     an object list onto the screen
src/cpc.asm        the machine: screen, palette, keyboard, page flipping
game/tank.asm      the sector: the player, the machines, the shells
game/flow.asm      the title, the briefing, the base, the endings
game/cockpit.asm   the hull you are sitting inside
game/text.asm      two faces: a panel font, and a stroke font for the title
tools/gen3d.py     writes src/gen_tab3d.inc
tools/prims.py     the primitive catalogue: footprints, heights, edges
tools/genfont.py   writes game/font.inc
```

The tables and the primitive catalogue come from
[Vector3DCPC](../Vector3DCPC), where they are developed with a demo of their
own; this repository carries the copy the game is built against.

Needs [rasm](https://github.com/EdouardBERGE/rasm) to assemble.  The tests
want a headless CPC with `run_us()`; without one, `make` still builds.
