# What was done, and what is left

Where the game stands.  Every figure here is **measured** on a headless 4MHz
CPC unless it says it is an estimate.

A frame used to cost **80415 microseconds** -- 12.4 a second -- on open
ground, and **179702**, 5.6 a second, with three machines in front of the
gun.  The same two scenes now:

| | before | now |
| --- | --- | --- |
| open ground | 80415, 12.4 a second | 12083 of work, **held at 50** |
| three machines, one close | 179702, 5.6 a second | 64903, **15.4 a second** |
| the middle of the field, across its cover | -- | 42400, 23.6 a second |

The binary is 19260 bytes at `&2000`, the tables 4096 of them.  `make test`
passes; `make soak` passes: a minute of random keys in each of the nine
sectors, then ten minutes of the whole game.

---

## Done

The numbers in brackets are the old list's, for anyone who had it open.

### Speed

**The frame is no longer held to the display.**  Not on the old list, and
the largest single thing.  The picture is worked out as a list of clipped
lines while the previous frame is still waiting to be shown; the buffers are
swapped by the flyback interrupt; only the drawing waits for a buffer.  The
rate used to be fifty over a whole number, so 41ms of work was shown as 60;
now 42ms of work is 42ms.

**The game runs on a clock, not on the frame.**  The interrupt counts
fiftieths; each frame plays as many ticks as the last one took.  A busy
frame is less smooth and exactly as fast.  This is what made every other
item safe to do: no speed-up changes how the game plays.

**(1) One projection per corner.**  Depth, reciprocal and screen column are
worked out per footprint corner; a vertex pays one divide, its row.
`PROJXY` was 775 and is 501; a box is four corner passes and eight short
ones.

**(2) Rounding after the byte is dropped.**  Went further than planned: the
divide is sixteen bits throughout and the rounding is the carry out of the
last shift, so the `RND` table is gone and the answer is *unchanged* -- the
byte-for-byte tests did not have to move.  `PROJ` 426 to 291.

**(3) Lines by the byte.**  Unrolled by pixel pair with the pen patched in;
a loop of its own for upright lines.  A 200-line vertical was 6000 and is
2087; a 160-pixel horizontal was 3749 and is 2335.

**(4) Clearing by character row.**  Each row keeps the span that was drawn
in.  Clearing was 13960 on open ground and is 2017.

**(5) The combined multiply-divide.**  One loop over the bits with a running
remainder: 988 to 691 at worst, and half that when the multiplier fits a
byte, which in the slit it nearly always does.

**Scenery turned from a table.**  Not on the old list.  Cover stands on
whole cells, so its rotation is two reads of a table rebuilt when the
heading changes.

**The panel is drawn when it changes.**  It was 12508 a frame.  Sights,
panel and scanner together are now 1675.

### Correctness

**(6) The near plane.**  An edge that comes too close is cut at `z = 256`,
where the projection is a halving, instead of being dropped.  A machine can
drive right up to the slit and stay in one piece.

**(7) Hidden lines.**  One compare of two screen columns per wall says
whether it is seen from outside; an edge is drawn if either of its faces
is.  The test tables are generated with the catalogue.

**(8) The edge of the sector.**  A fence of posts and a rail, drawn when you
are within five cells of it.

**Cover is cover.**  Not on the old list.  A map of half-cells says where
the scenery stands; it stops you, the machines, and shells of both sides.

### The game

**(9) DEFEND.**  Sector four: a beacon in the middle of the field with five
hull points; the machines go for it rather than for you, and it has to be
standing when the clock runs out.

**(10) Five machines, five behaviours.**  A Scout circles and fires seldom.
A Tank closes to three cells and trades.  A Drone never fires: it rams, it
dies doing it, and nobody is paid.  A Heavy stands off at five cells and
fires quickly.

**(11) The Dreadnought.**  A turret that follows you whatever the hull is
doing; a slow heavy shell that takes two hull points and can be driven out
of; and plate that only gives from behind -- a hit from the front rings and
does nothing.

**(12) The supply post.**  One hull point, once, in the far half of every
sector but the first.

**(13) What is shooting at you.**  Enemy shells are solids in their own
colour, and there is a warning tone while one is in the air.

**(14) Pause and a way out.**  `P` and `ESC`.

**Every sector has its own ground.**  Not on the old list.  Ten pieces of
cover from ten shapes, placed from the sector number; nine colour themes.

### Presentation

**(15) Mountains, and a sun**, at infinity: a table of heights, and nothing
but the heading to work out.  About 1.2ms.

**(16) Explosions out of the machine itself.**  Its own edges, thrown
outward and falling for twelve ticks.

**(17) The engine speaks.**  Pitch eases toward the speed, goes rough on the
last hull point; a sweep on the scanner.

**(18) The sights say when you are on.**  They change colour and gain four
corner marks when a machine is lined up and inside the reach of a shell.

**The objective is on the panel**: how many are left, how many seconds, how
the beacon is doing.

### Packaging

**(19) A disc.**  `make disc` writes `build/steel.dsk` with an AMSDOS header
and a one-line loader; a test boots a 6128 from it and types `RUN"DISC`.

**(20) The stick.**  Joystick 0 does everything the keys do.

---

## Left

In the order I would do them.

### 1. See it on a real machine

Everything was measured in an emulator that is good but is not a CPC.  Two
things deserve eyes on hardware, or at least on a second emulator: the
buffer swap, which is done by writing the CRTC from the interrupt that falls
inside the flyback, and the keyboard scan, which pokes the PPI and the AY
while interrupts are running.  Nothing suggests either is wrong.  Neither
has been seen on glass.

### 2. Turn the machines from the table too

`SCENE` is 35ms with three machines up and most of that is no longer lines:
it is the general rotation -- two sixteen-bit multiplies an object, about a
millisecond -- and then the corners.  Cover gets its rotation from a table
because it stands on whole cells; machines do not, but their position could
be split into a cell and a remainder, the cell turned by the table and the
remainder by one byte multiply.  **Estimate: 2-3ms with three machines in
view.**  Small, but it is the largest piece of arithmetic left.

### 3. Clear two spans a row, not one

Each character row keeps one span.  Two things at opposite sides of the slit
clear everything between them, and a field of cover does exactly that:
clearing is 7.8ms in the field scene against 2 on open ground.  A second
span per row, merged when they touch, would take **an estimated 3ms** off a
frame that is 42.

### 4. Machines that find their way round

A machine that meets cover slides along it one axis at a time and takes a
side-step when it is stuck.  That is enough to stop them piling up against a
wall, and not enough to look as if they meant it.  The map of the ground is
already there to be read; a few bytes of "which way round did I start going"
per machine would do most of it.

### 5. Somewhere to keep a score

There is no table of best scores, and nothing is written back to the disc.
A campaign is twenty minutes; it wants to remember who finished it.

### 6. A tune

The AY has an engine, a gun, a warning and a blast, and silence on the
title.  A short piece for the title and the base, played off the same
interrupt, with the channel the engine uses left free in the sector.

### 7. Keys you can choose

The stick is done.  Remapping the keys is a screen of its own and a table of
six bytes; it was left because cursors, space and a stick cover nearly
everybody.

### 8. A tape, and a 464

The disc image wants a disc drive.  The game does not need 128K, or a disc
once it is loaded, so a tape image with a short loader is all a 464 lacks.

### 9. Meeting a machine

You pass through a machine, and it through you; only a Drone does anything
about meeting you.  Cover is solid and machines are not, which is
inconsistent.  It is last because the obvious fix -- make them solid -- has
a cost in play that wants trying rather than guessing: a Heavy that stands
off at five cells would also be a wall, in a sector that already has
walls.

---

## Not worth doing

**Sorting the display list.**  Lines are ORed in, so order does not show.

**A second reciprocal table for the vertical.**  The y axis is stored five
thirds larger instead, so one focal length serves both directions.

**Pitch.**  The tables do yaw only, and that is deliberate: it is what makes
a footprint free, an upright edge upright, and a hidden wall one compare.
A tank does not need it.

**More than three machines at once.**  Three close in is 65ms.  The campaign
varies what they are and what they want instead.
