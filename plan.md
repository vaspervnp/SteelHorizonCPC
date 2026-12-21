# What was done, and what is left

Where the game stands.  Every figure here is **measured** on a headless 4MHz
CPC unless it says it is an estimate.

A frame used to cost **80415 microseconds** -- 12.4 a second -- on open
ground, and **179702**, 5.6 a second, with three machines in front of the
gun.  The same scenes now, with the machines parked so that the scene is the
same scene every time:

| | at the start | now |
| --- | --- | --- |
| open ground | 80415, 12.4 a second | 12225 of work, **held at 50** |
| three machines, one close | 179702, 5.6 a second | 63494, **15.7 a second** |
| the middle of the field, across its cover | -- | 42356, 23.6 a second |
| hard up against cover | -- | 45462, 22.0 a second |

**The second line is the bench, not the fight.**  Parked machines do not
think.  With three Tanks alive round you, steering, feeling their way and
firing, a frame timed directly is 70 to 80 milliseconds: twelve to fourteen
a second.  A fiftieth of a second of the game costs about three milliseconds
then, and a frame that slow plays three or four of them.

The binary is 23014 bytes at `&2000` and ends two kilobytes short of the
second screen; the tables are 4096 of them.  `make test` passes, 117 checks;
`make soak` passes: a minute of random keys in each of the nine sectors, then
ten minutes of the whole game.  `make cap32` passes: the disc on a 6128 and
the tape on a 464, in a second emulator.

---

## Done first: the twenty

What follows is as it was written when it was done.  Some of it was changed
again by what came after -- the machines' behaviour above all -- and where
that is so the later section says how.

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

**(9) DEFEND.**  Sector four: a beacon in the middle of the field with
eight hull points (five, to begin with: see below); the machines go for it
rather than for you, and it has to be standing when the clock runs out.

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

## Done since: the nine that were left

The list this file used to end with, in the order it gave them.  One of them
turned out not to be worth doing, and said so when it was measured; one of
them turned up a fault that had been in the game since its first day.

### 2. Machines turned from the table

A place is a cell and a part of a cell.  The cell goes through the table
that cover already used; what is left over is two bytes that are never
negative, turned by four byte multiplies whose signs belong to the heading
and not to the object.  The three-machine scene went from 35498 to 34348 in
`SCENE`: 1.15 milliseconds, against the 2-3 that was guessed.  It is also
more accurate than what it replaced -- within a unit, where the sixteen-bit
rotation was within a third of a percent of the whole distance.

### 3. Two spans a row -- measured, and not done

Before writing it, eight scenes were photographed and the cost of clearing
them worked out three ways: as it is, with one tight span a row, and with
two.  Two spans are worth **half a millisecond at best** over one, which
does not pay for keeping them.  The same pictures showed what did matter:

**An object cut by the near plane cleared the whole slit.**  The cut ends
are not vertices, so the box round them was not known and all 96 by 120 was
cleared -- 15.5 milliseconds, every frame you were close to a piece of
cover.  A cut edge now reports where it ended up.  Hard up against cover
went from 53655 to 45462: **18.6 frames a second to 22.0**.

And the clear holds the interrupt off for a row of characters at a time
rather than a line at a time, which is five microseconds a line: 0.4ms.

### 4. Machines that find their way

They feel a cell and a half ahead on the map of the ground.  Met with cover
or the fence, a machine stops, turns on the spot to whichever side is open,
drives along the thing while it is still at its shoulder, and then turns
back for you; it remembers for two seconds which way round it was going,
and two machines at the same wall go opposite ways.  A shell knows who fired
it, and a machine whose shell bursts on cover stops standing where it is
and goes to find a shot.

**Drawing the path of a tank going round a wall is what found the fault.**
The tank cleared the end of the wall and drove away.  `BEARING` -- which
way to turn to face something -- had its sign the wrong way round, and had
had since the first commit: a machine exactly facing you came on, because
nought has no sign, and any other turned its back.  Every test put its
machines dead ahead of the gun, so every test passed.

Put right, two more things followed.  A heading is one of 64, so a machine
turned by sign alone rocks a step either side of you for ever and is never
*facing* you, which is when it fires: `BEARING` now has a dead band of
three degrees.  And a Scout or a Drone turns in a wider circle than the one
it is flying: left to itself it rings you for ever.  A Scout now stops to
bring its gun round; a Drone that has turned one way too long stops, turns
where it is, and runs again.

**And the game had to be made easier, because for the first time it was
hard.**  A scripted player who drove in circles and never fired used to
take no hits in a minute in any sector tried; with the steering right it
took twenty.  So: their shells are three quarters the speed of yours; no
more than two of them fly at once; no machine fires from over seven cells;
one that has just come in holds its fire for four seconds, and a Drone
hangs where it came in for as long; the beacon has eight hull points and not
five.  What the scripted players make of it now:

| | sits still | circles, never fires | fires, half a second slow | fires at once |
| --- | --- | --- | --- | --- |
| sector 1, two hull points | dead in 9s | untouched in 120s | clears it 2 in 3 | 3 in 3 |
| sector 2, two hull points | dead in 9s | dead in 32s | 0 in 3 | 3 in 3 |
| sector 4, the beacon, three | beacon falls, 27s | beacon falls, 27s | 0 in 3, lasts 34-43s of 45 | 2 in 3 |
| sector 5, three hull points | dead in 13s | dead in 20s | 0 in 3 | 3 in 3 |

### 5. A roll of honour, and the disc remembers it

Five scores and three letters each, shown when a campaign ends; the best is
on the title.  Letters are chosen with up, down and fire, so the stick will
do.  On the disc it is kept: read when the game starts, written when a score
gets onto it.

AMSDOS is long dead by then -- its workspace is the second screen -- so
`src/fdc.asm` talks to the 765 itself: motor, recalibrate, seek, nine bytes
of command, 512 of data, seven of result.  It writes to exactly one sector,
whose track and number the disc tool puts into the copy of the game that
goes on that disc, and **only if it has just read the game's own mark from
that sector**.  Copy the files to another disc and it finds no mark and
keeps no scores there.  The tests write a score, check the sector byte for
byte, reset, and read it back; and they check that a sector without the mark
comes through untouched.

Salvage also stops at 9999 now.  It used to wrap.

### 6. A tune

Eight bars in A minor for three voices, 337 bytes, played from the frame
interrupt so that it keeps time whatever the screen is doing.  It plays
everywhere but in a sector.  The AY is behind the same port as the keyboard,
so the keyboard scan now holds the interrupt off while it runs.

### 7. Keys you can choose

`K` on the title asks for six keys.  The title shows the keys as they stand,
by name.  The stick always works, and either of its buttons fires -- it was
only one of them before, and which one a given stick has is luck.

The title itself used to redraw every word of itself every frame, a quarter
of a second a turn, which is why a key had to be leant on.  It draws the
words once now and looks at the keys every fiftieth.

### 8. A tape, and a 464

`make tape` writes `build/steel.cdt`: the one file in twelve blocks at 2000
baud, about three minutes.  `RUN""` and PLAY.  The game ran on a 464 as it
stood; the tape was all it lacked.

### 9. You and the machines are solid

Neither may step into the other; each machine keeps you a cell off its
hull, which also keeps it out past the near plane, so a machine is never
seen cut through.  A Drone is exempt: it is a shell.  The worry was that a
Heavy standing off would be one more wall.  It is; and it comes round the
other walls to be one.

### And a second emulator

Not on the list, and worth more than most of it.  `tools/t_cap32.py` runs
the disc in Caprice32 on a 6128 -- title, a sector, destroyed, a name onto
the roll, a reset, and the name still there -- and the tape on a 464.  Two
emulators written by different people now agree about the interrupt that
swaps the buffers, the keyboard scan under it, and the disc controller.

---

## Left

In the order I would do them.

### 1. A person at the controls

The balance was set against scripts.  The table above says a slow player
does not get through the second sector on two hull points, and a script that
drives straight down a gun's line is not how anyone plays -- but nobody has
played it since the machines learnt to steer.  This is the first thing to
do, and it needs no code: `ETYPE` in `game/enemy.asm` is one line a machine,
and `FIRSTSHOT`, `GUNRANGE` and `HITBOX` are one number each.

### 2. See it on a real machine

Two emulators agree, which is better than one and is not a CPC.  What still
wants glass: the buffer swap from the interrupt inside the flyback, on each
kind of CRTC; and the disc -- the 765 loop moves a byte every 32
microseconds with 24 of them used, as the firmware's own does, but it has
only ever moved bytes for emulators, which do not mind how long it takes.
It writes one sector and only over its own mark; try it first on a disc
that does not matter.

### 3. What a tick costs

Three milliseconds with three machines driving, where it was two and a half
before they could find their way.  Most of it is asking which way to turn
(470 microseconds a think), working out a step that has usually not changed
since the last think (ENSPEED, 150), and testing every step against the
map.  Keeping the last step and the last answer for a think or two would
take a third off -- **an estimate: a millisecond a tick, two or three a
frame in a fight**.

### 4. Machines are not solid to each other

They pass through one another.  It shows most when two go round the same
wall the same way.

### 5. The keys are forgotten

The roll goes on the disc and the six keys do not.  There is room in the
same sector.

### 6. M and W

In the four-by-five face they are each other upside down, which is right,
and at a glance they are the same letter, which matters now that the title
names keys.

---

## Not worth doing

**Two spans a row in the clear.**  Measured: half a millisecond.  See above.

**Sorting the display list.**  Lines are ORed in, so order does not show.

**A second reciprocal table for the vertical.**  The y axis is stored five
thirds larger instead, so one focal length serves both directions.

**Pitch.**  The tables do yaw only, and that is deliberate: it is what makes
a footprint free, an upright edge upright, and a hidden wall one compare.
A tank does not need it.

**Scores on the tape.**  A tape that is written to is a different machine's
worth of trouble.  The roll lasts the evening there.

**More than three machines at once.**  Three close in is 65ms to draw and
three more a tick to think.  The campaign varies what they are and what
they want instead.
