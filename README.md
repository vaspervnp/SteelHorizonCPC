# Steel Horizon

A 3D tank battle for the Amstrad CPC, in wireframe, written in Z80.

You command the last armoured unit on a dead world.  Machine columns cross
the plain sector by sector.  You hold the line, you take what you can from
the wrecks, and you spend it on the only thing that matters: getting out of
the next sector alive.

![Steel Horizon](docs/steel-horizon.png)

```
make            # the tables, the fonts, the tune, build/tank.bin
make disc       # build/steel.dsk: put it in a CPC and type RUN"DISC
make tape       # build/steel.cdt: for a 464, RUN"" and press PLAY
make play       # a few seconds of sector one in a headless CPC, as a sheet
make bench      # where a frame's microseconds go, and what a tick costs
make test       # the arithmetic, the picture, the rules, the disc
make soak       # a monkey at the controls: every sector, then ten minutes
make cap32      # the disc and the tape in a second emulator, Caprice32
```

`build/steel.dsk` is a plain DATA-format disc with the game, a one-line
loader, and the roll of honour and the keys you chose on it.  `build/steel.cdt` is the same game as
a tape, for a machine with no disc drive.  The binary itself,
`build/tank.bin`, loads at `&2000` and is entered there.  It takes over the
machine: mode 0, both ROMs paged out, so all 64K is RAM and the timing is
ours.  It runs on a 464 as it stands.

```
    left / right      turn                    the stick does all of this
    up / down         drive, reverse          as well, and either of its
    space             fire                    buttons fires
    P                 pause
    ESC               give the sector up
    K                 on the title: choose your own six keys;
                      the disc remembers them
```

Nine sectors, five kinds of machine that behave differently from each other
and find their way round cover, and round each other, to get at you, four
kinds of orders, a base between sectors where the salvage you took is the
money you spend, a tune wherever there is no engine to listen to, and a roll
of honour that the disc remembers.  The whole design is in [docs/design.md](docs/design.md); what
was done to get here, with what each piece bought, and what is still worth
doing, is in [plan.md](plan.md).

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
four fixed scenes: open ground at the start of a sector; the middle of the
field, looking across its cover; hard up against a piece of cover, which the
near plane cuts; and three machines parked in front of the gun, one of them
close.

| microseconds | open ground | the field | against cover | three machines |
| --- | --- | --- | --- | --- |
| reading the keys and the stick | 515 | 525 | 519 | 519 |
| the game, with the machines parked | 357 | 763 | 846 | 1085 |
| the mountains | 1234 | 1246 | 2071 | 1197 |
| the world, into a list of lines | 4537 | 19169 | 23143 | 34363 |
| the fence | 179 | 179 | 179 | 183 |
| clearing what was drawn | 1926 | 7515 | 7634 | 10061 |
| drawing the list | 1603 | 10919 | 8995 | 12562 |
| sights, panel, scanner | 1680 | 1694 | 1703 | 2971 |
| **work in a frame** | **12092** | **42071** | **45156** | **63002** |
| **frames a second** | **50** | **23.8** | **22.1** | **15.9** |

Open ground is twelve milliseconds of work and then a wait: it is held to the
display's fifty.

**One row of that table flatters the game, and it is the second.**  The
scenes are fixed so that two builds can be compared, which means the
machines in them are parked and are not thinking.  A machine that is driving
costs real time, and `tools/t_tick.py` says how much: it stages five fights
with three machines alive and calls the game's own tick ninety-six times in
each.

| a tick, microseconds | the mean | the worst |
| --- | --- | --- |
| three Tanks coming on, you standing | 1427 | 2798 |
| three Tanks coming on, you driving and firing | 1944 | 2908 |
| three Tanks standing off, you driving into them | 1891 | 2962 |
| a Scout, a Tank and a Heavy, you driving | 1979 | 2965 |
| three Tanks down one line, you standing | 1517 | 3099 |

Steering is 374 microseconds a think and feeling the way ahead another 250;
nothing may step into anything else, and what keeps all of it cheap is not
asking.  A machine that is standing has no step to take.  One still on the
half-cell it was on has nothing to ask the map.  Once every four ticks one
pass notes which machines are anywhere near you and near each other, so that
the rest are asked nothing and ask nothing.  A Tank or a Heavy that has its
quarry dead ahead keeps that answer for one more think before it asks again.
Your own step is kept for as long as you hold your heading, and with no
shell in the air the pass over the shells is one compare.  It used to be 2.0
to 3.7 milliseconds a tick, the worst of them five and a half.

A frame that takes three fiftieths to draw plays three of those on top of
its picture.  Four fights left to the game's own loop for 120 frames, three
machines alive in the sights: the game is 2.8 milliseconds of a frame of 46
with you standing, and 4.5 to 6.2 of a frame of 48 to 61 with you driving
among them.  The picture is the rest.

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

**Nothing is turned by multiplying sixteen bits.**  A place is a cell and a
part of a cell.  A small number times a cosine is a table that is made once
a heading, so the cell's part is four reads; cover, which stands on whole
cells, is done there.  What moves has the part of a cell left over, two
bytes that are never negative, and those are turned by four byte multiplies
-- which is also closer to the truth than the sixteen-bit rotation was,
because `SC`'s one part in 255 is now applied to at most a cell and not to
the whole distance.

**Only what was drawn is cleared**, a character row at a time: each row
remembers the span of columns anything was drawn in.  That used to give up
when the near plane cut something -- the cut ends are not vertices, so the
whole slit was cleared, fifteen milliseconds of it, whenever you were hard
up against cover.  Now a cut edge reports where it ended up, and standing
next to a wall costs what looking at one does.  The horizon never moves, so
it is never redrawn -- the one line it is on is cleared to the horizon's own
colour.  The panel is not cleared at all: each buffer remembers the figures
it is showing and is touched only when they change.

(A second span a row, for two things at opposite sides of the slit, was on
the list.  It was measured before it was written, on eight scenes: it is
worth half a millisecond at best, and was not written.)

Two decisions from before all that still do a good deal of the work.  You
are looking out of the tank through a **slit 96 by 120**, a little over a
third of the screen, and everything round it is hull, put up once.  And
objects are **culled before they are rotated, not after**.

## The inside of the tank

The hull round the slit is a picture, drawn in
[Aseprite](https://www.aseprite.org): `art/cockpit.aseprite`, and
`art/cockpit.png` exported from it, which is what the build reads.
`art/cockpit.lua` is the script that first drew it, through Aseprite's own
scripting.  To change it, open the `.aseprite`, draw, export the PNG over the
old one and `make`.  The picture keeps three promises, and
`tools/mkhull.py` names the first pixel that breaks one:

- it uses the game's sixteen pens, which are the file's palette;
- its right half is its left half in a mirror -- the game keeps the left
  and reflects it;
- it is black where the game writes: the slit, the glass on the left that
  the score and the hull are on, the scanner's glass on the right, and the
  window in the middle that the orders are counted in.  A layer that is not
  shown, *where the game writes*, marks them.

Pen 2, bright blue, is the one pen nothing in the world is ever drawn in,
so it is the hull's alone.

It had to cost next to nothing, because that is what there was: 904 bytes
of room, and no RAM that was not spoken for.  The left half is 5120 bytes
of screen -- the lintel over the slit, the wall beside it, the dash under
it -- and it is packed into **740**.  A piece is a string of tokens: so many
bytes as they are, so many the same as the row above, so many the same as
the byte before, so many from further back.  Every way of cutting a piece
into tokens is priced and the cheapest is the one written; a picture made
of plates, rivets and slats is mostly the row above.

And it is not in the program's room at all.  The display list had 2048
bytes, and the fullest it has been seen, with a monkey at the controls of
every sector, is 194.  It has 1024 now and the picture is kept in the other
half.  The file carries it above the tables, where the second screen is
going to be, and the first thing the game does is bring it down -- so the
file is 740 bytes longer, which is a thirteenth block on the tape, and the
program has 896 bytes to grow into where it had 904.

A sector begins by unpacking the three pieces into the map of the ground,
which nothing is using just then, and copying each into both buffers, the
right half backwards with the two pixels of every byte changed over.  That
is four tenths of a second, once a sector; the lines it replaced took an
eighth.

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

`tools/t_play.py` plays the rules, more than sixty of them, one at a time: a
shell reaches a tank and is paid for; cover stops a shell, theirs as well; a
machine that is not facing you turns until it is, and one that is keeps
that for a think, fires as often as its gun allows all the same, and keeps
nothing when it turns aside; a Tank goes round a wall to get at you, and the next one goes round the other way; a Drone rams and
nobody is paid; the Dreadnought's front plate rings and its back does not; a
machine is as solid as a wall, from whichever side you come at it, and so
are you to it; no machine drives through another, three that come down one
line end up abreast, two that meet along a wall get past each other, and
none comes in on top of one that is out; six keys can be chosen and the old
ones stop working; three seconds are three seconds whatever was drawn.
`t_flow.py` walks title, briefing, sector, debrief and base; `t_disc.py`
puts the disc in a 6128, types `RUN"DISC`, gets a score onto the roll and
checks the sector it was written to, byte for byte; chooses six keys, runs
the disc again and plays with them -- and checks that a sector without the
game's mark on it is never written at all.  `t_soak.py` leaves a monkey at
the controls for a minute in every sector and then ten minutes of the whole
game, and checks the machine is still the game.

`tools/t_hull.py` starts a sector and reads both buffers back a pixel at a
time against the PNG: the packing, the unpacking on the Z80 and the
reflection are all in that one comparison.  Then that the figures are on
the glass and the horizon is laid across the slit, that PAUSED comes and
goes and takes nothing with it, that a sector with a beacon has its line --
and that a display list with sixty-four lines too many stops at 768 bytes,
with the picture behind it as it was.

All of that is one emulator, and an emulator is somebody's reading of the
machine.  So `tools/t_cap32.py` puts the same disc in a second one,
Caprice32, and walks it through what leans hardest on the hardware being
what we think it is: AMSDOS loading the game and letting go, the buffers
swapped from the frame interrupt, the keyboard read under that interrupt,
and the disc controller talked to directly -- a score is put on the roll,
the machine is reset, the disc is run again, and the title has to show the
new name.  Then the tape goes into the same emulator set up as a 464: 64K,
no disc ROM, BASIC 1.0.  `RUN""`, PLAY, thirteen blocks, the title.

That is what caught the real bugs.  From before: an `add a,a` that
overflowed on screen row 199, an `add hl,de` that ate the carry picking a
pixel mask, a clamp that compared signed positions with an unsigned
subtract.  Then: an interrupt handler that did not save the flags, so that
once in a while a compare and its jump disagreed and the keyboard scan ran
on over the font; an assembler that does its sums in floating point, so that
`68/8` was 8.5 and the horizon was put back one row too low.  The same
sums twice more when the hull became a picture: `127/4` marked the wrong
columns for the horizon's first clear, which the new test caught, and
`DLEND/256` -- the page the display list stops in -- had come out one page
too high ever since it was written.  That had never mattered, because the
list never got there; it would have, once the picture was put behind it.

And the worst of them, which every test passed for as long as the tests put
machines dead in front of the gun: **the steering had its sign wrong.**  A
machine turned by the sign of a cross product, and the sign said "turn
away".  One that was exactly facing you came straight on, since nought has
no sign; one that was not turned its back and drove off.  It had been like
that since the first commit, and it was found by drawing the path of a tank
that was supposed to be going round a wall.  With it put right the machines
came for you properly for the first time, which is a different and much
harder game: a player who did nothing clever used to take no hits in a
minute and now took twenty -- so their shells were slowed to three quarters
of yours, no more than two may be in the air, and a machine that has just
come in holds its fire for four seconds.  Those figures were set against
three scripted players and have not been set against a person.

And one that no test caught, because every test drove at a machine head on.
When the game was made cheaper, the old build and the new were played side
by side in staged fights and every position, heading, shell and hull point
compared after every tick.  They parted at the forty-fourth: you could drive
into a machine from the side.  Put right, six fights in seven are the same
for thirty seconds, tick for tick, and the seventh differs by the one thing
that was meant to -- and there is a test now that comes at a machine from
the side.  The same was done when the variables were moved out of the file
and the tick was made cheaper again: eight fights, and the ten screens that
stand still, the same to the last byte.

## Layout

```
src/vec3d.asm      the transform: rotate, footprint, project
src/line.asm       line drawing for mode 0, the clipper, the display list
src/render.asm     an object list into a list of lines
src/cpc.asm        the machine: screen, clear, keys, clock, buffer swap
src/fdc.asm        one sector of the disc, read or written, without AMSDOS
src/ram.asm        scratch and variables below the program, out of the binary
game/tank.asm      the frame, the tick, the player
game/world.asm     the ground: cover, the map of it, the fence, the skyline
game/enemy.asm     the machines: how each kind behaves, and gets round things
game/shots.asm     shells in flight
game/hud.asm       sights, panel, scanner
game/sound.asm     the AY in a sector: engine, gun, warning, blast
game/music.asm     the AY everywhere else: three voices, off the interrupt
game/flow.asm      the title, the keys, the briefing, the base, the roll
game/cockpit.asm   the hull you are sitting inside: its picture, unpacked
art/cockpit.aseprite  that picture, in Aseprite; cockpit.png is its export
game/text.asm      two faces: a panel font, and a stroke font for the title
tools/gen3d.py     writes src/gen_tab3d.inc
tools/prims.py     the primitive catalogue: footprints, heights, edges, faces
tools/genfont.py   writes game/font.inc
tools/gentune.py   writes game/tune.inc, from the tune written out as bars
tools/mkhull.py    writes game/hull.inc, from art/cockpit.png
tools/mkdsk.py     writes build/steel.dsk
tools/mkcdt.py     writes build/steel.cdt
tools/harness.py   builds, boots a headless CPC and gets into a sector
tools/t_frame.py   what a frame costs, with the machines parked
tools/t_tick.py    what a tick costs, with them alive
```

Where it all is, with both ROMs out:

```
&0100   scratch: screen rows, vertices, corners, bands
&0600   the display list: 1024 bytes, and no line is begun past 768
&0A00   the picture of the hull, packed: 740 bytes, brought down at the start
&0E00   what the game keeps -- objects, machines, shells -- cleared at the start
&0F80   the stack: 128 bytes, and 48 is the deepest it has been seen
&1000   the map of the ground, 64 by 64
&2000   the program, growing up; make disc says how much room is left
&6CE0   the tables and the primitive catalogue, ending at &7FFD
&8000   one screen; the other is at &C000.  The file runs on into this
        one for as long as it takes to load: the hull's picture
```

The tables and the primitive catalogue began in
[Vector3DCPC](../Vector3DCPC); this repository carries the copy the game is
built against, and has since moved on from it.

Needs [rasm](https://github.com/EdouardBERGE/rasm) to assemble.  The tests
want a headless CPC with `run_us()`; without one, `make` still builds.
`make cap32` wants the Caprice32 snap and `xvfb-run`, and says so and stops
if they are not there.

None of it has been run on a real CPC.  It has been run on two emulators
that were written by different people, which is not the same thing.
