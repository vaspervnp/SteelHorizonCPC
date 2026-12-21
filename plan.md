# What was done, and what is left

Where the game stands.  Every figure here is **measured** on a headless 4MHz
CPC unless it says it is an estimate.

A frame used to cost **80415 microseconds** -- 12.4 a second -- on open
ground, and **179702**, 5.6 a second, with three machines in front of the
gun.  The same scenes now, with the machines parked so that the scene is the
same scene every time:

| | at the start | now |
| --- | --- | --- |
| open ground | 80415, 12.4 a second | 12092 of work, **held at 50** |
| three machines, one close | 179702, 5.6 a second | 63002, **15.9 a second** |
| the middle of the field, across its cover | -- | 42071, 23.8 a second |
| hard up against cover | -- | 45156, 22.1 a second |

**The second line is the bench, not the fight.**  Parked machines do not
think.  With three alive round you, steering, feeling their way and firing,
a fiftieth of a second of the game costs **1.4 to 2.0 milliseconds** -- it
was 2.0 to 3.7 -- and a frame in a fight plays two to four of them on top of
its picture.  `tools/t_tick.py` stages five fights and times it.

The program and its tables are 24573 bytes at `&2000`, whatever is in them:
the tables stand at the top, against the second screen, and the program
grows up towards them with **896 bytes** still to grow into.  It had 494.
Behind them the file carries the picture of the hull, 740 bytes more.
`make test` passes, 155 checks; `make
soak` passes: a minute of random keys in each of the nine sectors, then ten
minutes of the whole game.  `make cap32` passes: the disc on a 6128 and the
tape on a 464, in a second emulator.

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
baud -- thirteen, since the hull's picture came with it -- about three minutes.  `RUN""` and PLAY.  The game ran on a 464 as it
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

## Done after that: four of the six

Numbers three to six of the list this file ended with last time.  The other
two need a person and a machine.

### 3. What a tick costs

Measured first, in fights and not on the bench, and it was not where the
list said.  Steering was a sixth of it.  More than a third was a machine's
step: every one of the three, every other tick, asked the map twice and you
twice whether it might move -- standing still included.  And once you were
driving anywhere near them the dearest single thing was your own step, which
asked every machine in turn.

| a tick, microseconds, over 96 of them | before | now | the worst, before | now |
| --- | --- | --- | --- | --- |
| three Tanks coming on, you standing | 1954 | 1635 | 3071 | 2885 |
| three Tanks coming on, you driving and firing | 3407 | 2235 | 5486 | 3211 |
| three Tanks standing off, you driving into them | 3700 | 2304 | 5246 | 3133 |
| a Scout, a Tank and a Heavy, you driving | 3527 | 2261 | 5376 | 3098 |
| three Tanks down one line, you standing | 2070 | 1659 | 3549 | 3200 |

**A step that has nothing to ask asks nothing.**  A machine that is standing
has no step.  One still on the half-cell it was on has nothing to ask the
map: a step is under half a cell, so that is one bit of each low byte, and
it is most steps.  And once every four ticks one pass over the three
machines notes which of them you are within four cells of, and which are
within three and five of each other; a machine with nothing noted is asked
nothing, and you ask only the ones that are.  Three machines driving took
1285 microseconds a move and take 726; three standing off took 1921 and take
147.

**A step is kept for as long as the heading is.**  It depends on nothing
else.  A think coming on is 1471 down to 1158; standing, 888 to 749.

**Which way to turn** is the same two byte multiplies, with the squeeze read
off the top bytes instead of found by halving and looking, and the forward
vector read straight out of the table: 467 to 374, and the same answer on
1914 inputs out of 1914.

**It is the same game.**  With the machines left unsolid to each other --
which is the next item -- seven staged fights were played for 1500 ticks in
the old build and the new, and every position, heading, shell and hull point
was compared after every tick.  Six are the same to the last tick.  The
seventh parts at the forty-ninth, over one thing that was let stand: a Scout
brushing the corner of the square it keeps you out of used to stop for a
move, and now slides round it, because the whole step is asked about before
either half.  With that one thing put back in a scratch copy, all seven are
the same.

That comparison found what the tests had not.  The first cut of your own
step handed the wrong column to the test for a machine in your way whenever
the map had not been asked, so you could drive into a machine from the side.
Every test drove at one head on.  There is one now that does not.

**What it bought** is half the estimate this file made.  A millisecond a
tick it is, wherever you are driving; the two or three a frame it is not.
The picture is most of a frame and none of this touched it: the bench is
where it was.  In three staged frames with three machines alive in the
sights, the game's share went from 4617 microseconds to 3915, 3881 to 2464
and 3788 to 2324 -- three quarters of a millisecond to one and a half, in
frames of forty-five.  The worst tick there is, which is what a frame
stumbles on, is three milliseconds where it was five and a half.

### 4. Machines are solid to each other

No two may come nearer than two cells, both ways at once -- a Tank is two
cells long.  Two that are already that near may always move, or they could
never part; a Drone is in nobody's way and nobody is in its; and nothing
comes in on top of a machine that is out, which it used to do 17 times in
120.

They do more than stop.  A look ahead sees another machine as it sees a
wall, so one coming up behind another turns aside, goes round it, and stands
beside it: three that come down one line end up abreast.  Two that meet nose
to nose along a wall each step out and pass.  A Scout alone does not look:
it is never still long enough to be stuck behind anything, and it slides
past the others as it would past a wall.

What it costs is in the table above -- the one pass every four ticks, about
a hundred microseconds a tick at the worst -- and it costs you something as
well.  Three Tanks that used to arrive in a heap, where one line of fire did
for all of them, now stand in a row.  Eight games each, a scripted player
who turns to the nearest machine and fires when it is lined up; games won,
and the hull points it lost on average:

| | fires at once, before | now | half a second slow, before | now |
| --- | --- | --- | --- | --- |
| sector 1, two hull points | 8 of 8, 0.0 | 8 of 8, 0.0 | 3 of 8, 1.4 | 4 of 8, 1.5 |
| sector 2, two hull points | 8 of 8, 0.6 | 6 of 8, 1.0 | 1 of 8, 1.9 | 0 of 8, 2.0 |
| sector 4, the beacon | 7 of 8, 0.1 | 7 of 8, 0.1 | 0 of 8 | 0 of 8 |
| sector 5, three hull points | 8 of 8, 0.6 | 7 of 8, 1.1 | 1 of 8, 2.8 | 1 of 8, 2.9 |

Eight games is not many, and most of that is inside what eight games can
tell apart.  The second sector's quick player is the one line that moved.
And the player who drives in circles and never fires, who used to go two
minutes in the first sector without a mark on him, is now destroyed there
after seventy seconds, or ninety.
(With Scouts looking ahead like the rest, the fifth sector's went to 4 of 8:
Scouts dodging round each other are much harder to hit.  That is why they
do not.)  Nothing about the guns was changed to make up for it, and one
thing was tried: a Tank and a Heavy made to wait longer between shells
played every one of the thirty-two games that have Tanks in them exactly as
before, to the second.  What kills a script is a machine's *first* shell.

### 5. The disc remembers the keys

The six keys go in the sector the roll is in, after it, under the same sum:
written when they are chosen, and again whenever a score is.  The mark is
`SHR2` now, so a roll written by the last build is somebody else's sector
and is left alone.  Keys read off a disc are only taken if every one of them
is a key -- a row there is, a bit on it -- because a sum can be right about
nonsense.  The tests choose six on the title, check the sector, run the disc
again and play with them; and check that a sector without the mark is not
written when keys are chosen either.

### 6. M and W

They are five wide, and everything else is still four: in four columns an M
and a W are the same block with its two full rows a line higher or lower.
A row of the face is five bits now, and whatever writes one of the two moves
along six.  The letters on the roll are six apart whatever they are, so the
mark under the one being chosen stays under it.

---

## Done after that: room, and the rest of a tick

Numbers three and four of the list this file ended with last time.  The
other two still need a person and a machine.

### 3. Room

There were 494 bytes between the end of the program and the second screen.
There are **904**; there were 1021 before the next item spent 117 of them on
speed.

The list said the quickest couple of hundred back were the passes that had
been unrolled a machine at a time.  They are what the last round's speed is
made of, and they are still unrolled.  The room came from things that cost
nothing to run.

**What the game only ever writes was in the file.**  The list of objects,
what is kept about each machine and each shell, what the panel and the
scanner last drew: 377 bytes that the program fills in for itself, assembled
as noughts and loaded off the disc.  They are below the program now, from
`&0E00`, under the stack; a routine at the start clears them and builds the
object list from a table of six lines.  270 bytes, net of the routine.  The
stack is left 128 bytes; the deepest it was found -- the disc, the keys, the
roll, and a monkey driving every sector -- was 48.

**The tables are at the top, and the program grows up to them.**  They have
to start on a page, and standing after the program they cost whatever it
took to reach the next one: shortening the program gave nothing back until
it had been shortened by a page.  Now they end three bytes short of the
second screen whatever the program does, the gap is all in one place, and
the build stops if the two meet.  About 150 bytes that were padding; and
three routines of the transform that only the arithmetic tests call are
assembled for the tests and not for the game.

**Text is asked for in one line.**  Twenty-seven places loaded a pen, a
column, a row and a string and called the printer.  They call a routine that
reads the four out of the bytes after the call.  102 bytes.

The file is 24573 bytes now and always will be, so `make disc` and `make
tape` say how much of it is spare.  The tape is the twelve blocks it was.
And it is the same game: ten screens that stand still are the same byte for
byte in the old build and the new, and eight staged fights are the same
after every one of 1500 ticks.

### 4. What is left of a tick

| a tick, microseconds, over 96 of them | before | the same game, cheaper | and the answer kept | the worst, before | now |
| --- | --- | --- | --- | --- | --- |
| three Tanks coming on, you standing | 1635 | 1553 | 1427 | 2885 | 2798 |
| three Tanks coming on, you driving and firing | 2235 | 2004 | 1944 | 3211 | 2908 |
| three Tanks standing off, you driving into them | 2304 | 2009 | 1891 | 3133 | 2962 |
| a Scout, a Tank and a Heavy, you driving | 2261 | 2045 | 1979 | 3098 | 2965 |
| three Tanks down one line, you standing | 1659 | 1566 | 1517 | 3200 | 3099 |

**First, what could be had for nothing.**  Four things; and after them the
old build and the new were played side by side again, eight staged fights of
1500 ticks, every position, heading, shell and hull point the same after
every tick.

- *Shells.*  The pass over the four of them was made every other tick
  whether or not one was in the air.  A count is kept, and with none the
  pass is a compare: 83 to 100 a tick became 20 to 57.
- *Your step* is a look in the table and three shifts each way, and it
  depends on your heading and on whether you are going forward or back.  It
  is kept until one of them changes.  About 75 a tick, driving.
- *The map* was asked through a call that saved and put back what it was
  asked with.  It is read in line: 83 to 180 became 52 to 120.
- *You, asking the machines* whether you may step, went through one routine
  on an index register for all three.  Each has its own few lines now, with
  its addresses written out: 458 to 721 a tick, driving, became 367 to 595.

Together, 82 to 295 a tick, for 85 bytes.

**Then the answer kept**, which is the one the list named, and which is not
the same game.  A Tank or a Heavy that finds its quarry dead ahead keeps
that for its next think and asks again on the one after.  One that is
turning asks every time, as before; one that has turned aside to go round
something keeps nothing.  It fires on the kept answer as it would on a new
one, so its gun comes round exactly as often as it did, and there is a test
that says so.  In the five fights a machine that had just thought was facing
its quarry between 69 and 96 times in a hundred, so a third to nearly a half
of the asking goes: 49 to 126 a tick, for 32 bytes.  A Tank coming straight
on thinks for 1117 microseconds and then for 361, where it was 1101 and then
778; one that is turning pays ten more than it did, for being asked whether
it has an answer kept.

That is half what the list promised, as last time and for the same reason:
the estimate was made before which way to turn came down from 467 to 374,
and it counted every think.

What it does to the game was measured two ways.  Seven staged fights of 2000
ticks with the machines' shells counted -- you standing, crossing their
front and back, circling, weaving at them: 126 fired and 99 hull points
taken without it, 123 and 98 with.  (Holding fire on the kept think as well:
120 and 95.  That is why it does not.)  And the scripts, eight games each,
games won:

| | fires at once, before | answer kept | half a second slow, before | answer kept |
| --- | --- | --- | --- | --- |
| sector 1, two hull points | 8 | 8 | 3 | 2 |
| sector 2, two hull points | 7 | 8 | 2 | 2 |
| sector 4, the beacon | 7 | 7 | 1 | 1 |
| sector 5, three hull points | 8 | 8 | 2 | 1 |

**That "before" is not the table further up, and it is the same game.**  The
build it was played on is tick for tick the one that scored 8, 6, 7, 7 and
4, 0, 0, 1; all that changed is that a tick costs less.  But a script looks
at the game every fifth frame, a cheaper tick moves where the frames fall,
and a game that turns on one shell turns the other way.  So that is what
eight scripted games can tell apart -- a game or two -- and keeping the
answer is inside it.

**What it bought, in frames.**  Four fights left to the game's own loop for
120 frames, three machines alive in the sights, before all of this and
after:

| microseconds | the game, of a frame | now | the frame | now |
| --- | --- | --- | --- | --- |
| three Tanks coming on, you standing | 3265 | 2773 | 46908 | 46101 |
| three Tanks coming on, you driving | 5531 | 4471 | 49796 | 47660 |
| three Tanks standing off, you driving | 6384 | 4804 | 60269 | 58690 |
| a Scout, a Tank and a Heavy, you driving | 7432 | 6179 | 61918 | 60724 |

Half a millisecond to a millisecond and a half of the game, and a frame one
to two shorter, in frames of fifty: two to four in a hundred.  The picture
is still nine tenths of a fight.

**Tried, and taken out again:** a look at the top bytes before the exact
test, when you ask a machine whether you may step.  The fights got dearer,
2004 to 2038 and 2009 to 2046: a machine near enough to be asked at all is
usually near enough to get past the look.

---

## Done after that: the inside of the tank, as a picture

Asked for: the inside of the tank as graphics with some detail to them,
made in Aseprite.  It was twenty-six lines out of a table.

**The picture.**  `art/cockpit.aseprite`, 160 by 200 in the sixteen pens,
drawn through Aseprite's scripting by `art/cockpit.lua` and exported as
`art/cockpit.png`, which is what the build reads -- so it can be changed by
hand in Aseprite and exported again, and the script is then only how it
began.  A wall each side of the slit: a rib, plates with their seams and
rivets, a conduit clamped to them, a gauge, two lamps, a lever in its slot,
a grille, the maker's plate, a caution plate.  A frame round the slit with
its bolts and mitres.  A dash: two pieces of glass in their bezels, a
window between them, a dial, six lamps, slats and chevrons.  It is a
script's drawing, and somebody with the file open could draw a better one;
everything it has to go through is there.

**Three promises**, which `tools/mkhull.py` checks and reports by the pixel:
the sixteen pens and no others; the right half the mirror of the left; and
black wherever the game writes.

**What moved on the dashboard.**  The score, the hull and, where there is
one, the beacon are on the left glass.  What the orders count is in the
window in the middle, under the sights.  The scanner is where it was, on
the right glass, without its label.  PAUSED is written across the top of
the scanner, which puts its own dots back.

**What it cost, measured.**

| | before | now |
| --- | --- | --- |
| the hull, in the file | 131 bytes of line table | 740 bytes of picture, for 5120 of screen |
| room for the program to grow into | 904 | 896 |
| the file | 24573 | 25316 |
| the tape | twelve blocks | thirteen |
| the display list | 2048 bytes | 1024, and no line begun past 768 |
| putting the hull up, both buffers | 125 ms | 403 ms, once a sector |
| a frame: open ground, field, close, busy | 12092, 42071, 45156, 63002 | 12087, 42099, 45126, 63061 |
| a tick, the five staged fights | 1427 to 1979 | the same, to the microsecond |

**Where the room came from.**  Not from the 904.  The display list had 2048
bytes; the fullest it gets was measured -- a monkey at the controls for
fifty seconds of each sector and four minutes of the whole game, the list's
length read every fiftieth of a second -- and is **194**.  Three machines
parked in front of the gun are 114.  So the list has half of what it had,
and the picture is kept packed in the other half, from `&0A00`.  It cannot
be assembled there, because that is below where the file loads; the file
carries it above the tables, where the second screen is going to be, and
`START` brings it down before either screen is cleared.  It is unpacked
into the map of the ground, which nothing is using between one sector and
the next, and copied from there.

The packing is its own: so many bytes as they are, so many the same as the
row above, as the byte before, or from further back, with the cheapest of
all the ways of cutting a piece into those.  The three pieces come to 46,
351 and 334 bytes.  The unpacker is 75 bytes, what puts a piece on the
screen and reflects it 72, and what sends the three pieces through both 52;
the line table and the routine that drew it were nearly as much, which is
why the program is only eight bytes longer.

**What it found.**  Rasm does its sums in floating point, and has caught
this project before.  `DLEND/256`, the page at which the display list stops
taking lines, had come out a page too high ever since it was written: the
list would have run four bytes into the variables before it stopped.  It
never got within a kilobyte of there.  With the picture put straight after
the list it would have mattered, so the limit is now a page number and
`tools/t_hull.py` fills the list and looks.  And my own `127/4`, marking
the row the horizon is in so that the first clear lays it across the slit,
marked the wrong columns; the same test caught that, and nothing else did,
because the picture test leaves the horizon out.

**Checks.**  `tools/t_hull.py`, nineteen of them: both buffers against the
PNG pixel for pixel, the figures on the glass, the horizon, the pause, a
sector with a beacon, the full list.  `make test`, `make soak` and
`make cap32` pass with it: AMSDOS on a 6128 loads the longer file, and a 464
loads its thirteen blocks.

---

## Left

In the order I would do them.

### 1. A person at the controls

The balance was set against scripts, and still is.  The tables above say a
player half a second slow gets through the second sector on two hull points
twice in eight or not at all, and that the same game on a quicker build
moves a script's score by a game or two -- so they are a coarse gauge, and a
script that drives straight down a gun's line is not how anyone plays.
Nobody has played it since the machines learnt to steer.
This is the first thing to do, and it needs no code.  `ETYPE` in
`game/enemy.asm` is one line a machine; `GUNRANGE` and `HITBOX` are one
number each; and the one the scripts say matters most is `FIRSTSHOT`, how
long a machine that has just come in holds its fire.

### 2. See it on a real machine

Two emulators agree, which is better than one and is not a CPC.  What still
wants glass: the buffer swap from the interrupt inside the flyback, on each
kind of CRTC; and the disc -- the 765 loop moves a byte every 32
microseconds with 24 of them used, as the firmware's own does, but it has
only ever moved bytes for emulators, which do not mind how long it takes.
It writes one sector and only over its own mark, now when keys are chosen as
well as when a score is made; try it first on a disc that does not matter.

### 3. The tick, if more is ever wanted of it

Of the 1.4 milliseconds with three Tanks coming on, the machines' steps are
about 530 microseconds and their thinks about 530; the pass that notes who
is near whom is 90, the sound 85, and the rest is you and the shells.  What
is still there to be had, dearest first, and all of it **estimated**:

You pushing at a machine that will not move asks the machines afresh for
each of the three places you might step to instead -- 370 to 600 a tick.
Asked once, and all three answered from it, that would be perhaps 150 to
200 less in those ticks; nobody pushes at a machine for long.  A think's own
housekeeping, apart from which way to turn and feeling ahead, is 250
microseconds, most of it reached through an index register.  The pass that
notes who is near is 400, once in four ticks.  A Scout and the
Dreadnought's turret ask which way to turn every think still.

### 4. Room, if more is ever wanted of that

896 bytes, so the next thing can be written before it is paid for, and 284
more beside the picture of the hull, which a richer picture would want
first.  The passes unrolled a machine at a time are still the couple of
hundred bytes they were, at the price of the speed they bought.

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

**More than three machines at once.**  Three close in is 63ms to draw and
two more a tick to think.  The campaign varies what they are and what
they want instead.

**Slower guns, to make up for machines that stand abreast.**  Tried: not one
scripted game in thirty-two went differently.  See above.

**A cheap look before the exact one, when you ask a machine if you may
step.**  Tried: dearer.  See above.

**Holding fire on a kept answer.**  Tried: three shells fewer in 123, and
nothing saved by it.  See above.
