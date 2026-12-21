# Steel Horizon

A tank battle for the Amstrad CPC, in wireframe, on the tables in
`src/gen_tab3d.inc`.

You command the last armoured unit on a dead world.  Machine columns cross
the plain sector by sector.  You hold the line, you take what you can from
the wrecks, and you spend it on the only thing that matters: getting out of
the next sector alive.

## The loop

```
   MENU  ->  BRIEFING  ->  THE SECTOR  ->  DEBRIEF  ->  THE BASE  ->  next
                               |                                        |
                               +----------- you are destroyed ----------+
                                                  |
                                              GAME OVER
```

One mission is one sector: a fenced plain, its own scatter of cover in its
own colours, its own mix of machines, one objective.  Clear it and you fly
out with whatever salvage you earned.  At the base you spend it.  Then the
next sector, which is worse.

## The ground

A sector is a square of plain inside a fence, under a skyline that tells you
which way you are facing.  Ten pieces of cover stand on it -- slabs, ramps,
columns, walls -- placed from the sector's number, so sector five is always
the same sector five and never looks like sector six.

Cover is cover.  It stops you, it stops the machines, and it stops shells:
yours and theirs.  A wall between you and a Heavy is worth more than a hull
point -- for as long as the Heavy stays on the other side of it, which is
not for ever: see below.

And the machines are as solid as the cover is.  You cannot drive through
one, nor it through you: each keeps the other a cell away from its hull.
Nor can one drive through another: no two of them come nearer than two
cells, so three that arrive together stand in a row and are three targets,
not one.  The one exception is the Drone, which is not in the way of
anything.  It is a shell, and meeting you is what it is for.

## The machines

| | shape | hull | what it does | worth |
| --- | --- | --- | --- | --- |
| **Scout** | six-sided column | 1 | fast; circles you, and fires seldom | 100 |
| **Tank** | box | 1 | closes to three cells, faces you, and trades | 200 |
| **Drone** | octahedron | 1 | fastest of all; never fires -- it rams | 200 |
| **Heavy** | wide box | 3 | slow; stands off at five cells and fires quickly | 500 |
| **Dreadnought** | eight-sided tower with a turret | 6 | see below | 2000 |

A Scout comes straight in from a distance and then steers for a point abeam
of you, which is a circle: it is never where the gun is pointing.  It is too
quick to bring its own gun round while it runs, so when it means to fire it
stops and turns -- and that is when to hit it.

A Drone does not shoot at all.  When it comes in it hangs where it is for
four seconds, turning to face you; then it makes its run, faster than you
are until you have bought an engine, and when it arrives it costs you a hull
point and itself -- and a Drone that dies on your hull pays nothing.  Shoot
it while it is hanging there.  One that misses cannot turn tightly enough to
come straight back: it flies on, stops, turns where it is, and runs again.

**They find their way.**  Every machine feels the ground a cell and a half
ahead of it.  Met with cover, or the fence, it stops, turns on the spot to
whichever side is open until the way ahead is clear, drives along the thing
for as long as it is still there at its shoulder, and only then turns back
for you.  It remembers for a couple of seconds which way round it was going,
so the next corner of the same wall is taken the same way; and two machines
that meet the same wall go round it opposite ways, so you are flanked.

Another machine in the way is gone round like a wall.  One that comes up
behind another turns aside, passes it and stands beside it; two that meet
nose to nose along a wall each step out and go by.  A Scout does not bother:
it is never still long enough to be stuck behind anything, and slides past.
And a machine never comes in on top of one that is already out.

**And they know when they have no shot.**  A shell knows which machine fired
it.  When a Tank or a Heavy stands off at its range and its shell bursts on
cover, it stops standing: it moves on, round whatever is in the way, until
it has you in the open again.  Hiding behind a wall buys time, not safety.

**Their shells can be seen coming.**  Yours crosses twelve cells in a
second; theirs is three quarters as fast, an orange crystal in the air with
a warning tone under it, and there are never more than two of them flying.
A machine fires along its own nose at where you are, not at where you will
be: drive across its line and the shell goes behind you; drive down the
line, or sit still, and it does not.  It is still half as fast again as a
tank on the engine it started with, so backing straight away from a gun is
no answer either.  No machine fires from more than seven cells, and yours
carries twenty: range is the one thing you start with more of.

The **Dreadnought** appears once.  Its hull comes round slowly; its turret
does not, and follows you whatever the hull is doing.  It fires a heavy
shell: slow enough to see coming and to drive out of, and worth two hull
points if you do not.  And its plate only gives from behind.  A shell that
strikes it from the front rings and does nothing, so the last sector is
spent getting round the back of something that is always turning to face
you.

## The objectives

| | what it asks |
| --- | --- |
| **CLEAR** | destroy a given number of machines |
| **SURVIVE** | stay alive while they keep coming, for a set time |
| **HUNT** | one marked machine comes out first; kill it and withdraw |
| **DEFEND** | a beacon in the middle of the field must still be standing when the clock runs out |

In a DEFEND sector the machines are not after you.  They go for the beacon,
which has eight hull points and cannot move, and the panel shows how it is
doing.  Left alone it falls with a third of its time still to run.  You are
the only thing in the sector that can stand between.

The panel always says what is still owed: machines left, seconds left, or
the beacon's state.

## The campaign

Eight sectors, then the last one.

| # | sector | objective | the column |
| --- | --- | --- | --- |
| 1 | Approach | CLEAR 3 | Tanks |
| 2 | Ridge | CLEAR 4 | Tanks and Scouts |
| 3 | Cauldron | SURVIVE 40s | a steady feed of Tanks |
| 4 | Beacon Field | DEFEND 45s | Scouts and Drones |
| 5 | Shoal | CLEAR 6 | Drones and Scouts |
| 6 | Anvil | HUNT | a Heavy, among Tanks |
| 7 | Long Dark | SURVIVE 55s | Scouts and Drones |
| 8 | The Wall | CLEAR 6 | Heavies and Tanks |
| 9 | Steel Horizon | HUNT | the Dreadnought |

Never more than three machines are in the sector at once; when one is
destroyed the next comes in eight cells away, and holds its fire for four
seconds while you find it.

## Salvage and the base

Everything you destroy pays, and what it pays is both your score and your
money: there is one number, and spending it is the cost of surviving.  A
campaign played for score is a campaign played with a weak tank.  That is the
whole economy, and it is enough.

Between sectors you are at the base.  Repair is free -- the hull comes back
full.  Upgrades are not.

| line | what it buys | to start | I | II | III |
| --- | --- | --- | --- | --- | --- |
| **Armour** | hull points | 2 | 3 | 4 | 5 |
| **Gun** | the wait between shells, in fiftieths | 56 | 40 | 28 | 16 |
| **Engine** | how quickly you cross a sector, and outrun a Drone | | | | |
| **Scanner** | how far the scanner sees | | | | |
| **Shell** | how far a shell flies, in half-cells | 40 | 52 | 64 | 80 |

Each level costs 500, then 1500, then 4000.

There is also a **supply post** in every sector but the first: a turning
octahedron somewhere in the far half of the field.  Drive into it and it
gives you one hull point back, once.  It is never where you want it.

Salvage stops at 9999: four figures is all the panel has room for.

## The scoring

| | |
| --- | --- |
| a machine destroyed | as the table above |
| the objective met | 1000 |
| each hull point still on you | 250 |
| each second left on a timed sector | 10 |
| no damage taken at all | 1000 |

## The roll of honour

When a campaign ends -- won, or lost -- the five best scores there have been
are shown, best first.  A score that belongs among them is put in its place
and three letters are asked for: up and down change a letter, fire keeps it,
so it can be done on the stick.  The best of all is on the title, with the
name beside it.

On the disc the roll is kept: it is read when the game starts and written
back when a score gets onto it.  On a tape it lasts until the machine is
switched off.

M and W are the two letters five dots wide, on the roll and everywhere else.
In four they are the same letter upside down.

## What you are told

The **sights** are white, turn red when something has got through, and
change colour and gain four corner marks when a machine is lined up and
inside the reach of your shell.  The **scanner** has a sweep and a dot for
every machine in range.  The **engine** note rises with your speed and goes
rough on your last hull point; there is a **warning tone** for as long as an
enemy shell is in the air, and enemy shells are solid things in their own
colour that you can watch come in.  A destroyed machine comes apart into its
own edges.

Everywhere but in a sector there is a **tune**: eight bars in A minor for
three voices -- a bass in quavers, the tune itself, and the chord a note at
a time over the top.  It stops when a sector begins, because there the three
voices are the engine, the gun and the blast, and comes back when it ends.

## The controls

```
    left / right      turn                    the stick does all of this
    up / down         drive, reverse          as well, and either of its
    space             fire                    buttons fires
    P                 pause
    ESC               give the sector up

At the base, up and down pick a line and fire buys it; the last line is
LAUNCH, which takes you to the next sector.
```

Those six keys are only where they start.  **K** on the title asks for each
in turn -- forward, back, left, right, fire, pause -- and whatever key goes
down next is it; the title then shows the keys as they stand.  ESC cannot be
given away, and the stick works whatever was chosen.  On the disc the six
are kept beside the roll, and are the keys the next time it is run.

## What the machine can afford

Measured on a 4MHz CPC in mode 0, over four fixed scenes: open ground at the
start of a sector, the middle of the field looking across its cover, hard up
against a piece of cover, and three machines in front of the gun with one of
them close.

| microseconds | open ground | the field | against cover | three machines |
| --- | --- | --- | --- | --- |
| the keys and the stick | 515 | 525 | 519 | 519 |
| the game, with the machines parked | 357 | 763 | 846 | 1085 |
| the mountains and the fence | 1413 | 1425 | 2250 | 1380 |
| the world, into a list of lines | 4537 | 19169 | 23143 | 34363 |
| clearing what was drawn | 1926 | 7515 | 7634 | 10061 |
| drawing the list | 1603 | 10919 | 8995 | 12562 |
| sights, panel, scanner | 1680 | 1694 | 1703 | 2971 |
| **work in a frame** | **12092** | **42071** | **45156** | **63002** |
| **frames a second** | **50** | **23.8** | **22.1** | **15.9** |

The machines in those scenes are parked, so that the scenes are the same
every time.  Driving, they cost more.  A machine thinks for anything from
three hundred and fifty microseconds to thirteen hundred -- which way to
turn is still the sign of a byte multiply, but it takes two of them and a
dead band, and the way ahead has to be felt -- and
each one's step is checked against the cover, the fence, you and the other
two, when any of those is near enough to be worth asking about.  The three
hundred and fifty is a Tank or a Heavy that had you dead ahead a think ago:
it keeps that answer for one think, eighty milliseconds, and asks again on
the next.  With three of them hunting, a fiftieth of a second of the game is
**1.4 to 2.0 milliseconds**, three at the worst, and a frame that took three
fiftieths to draw plays three of them on top of its picture.

Two things follow from all this, and they set the shape of the design.

**The game does not run at the speed of the picture.**  It runs on a clock:
fifty ticks a second, counted by the interrupt, and each frame plays as many
ticks as the frame before it took to draw.  A shell crosses the plain in the
same time on open ground at fifty frames a second as it does at fourteen
with three machines up.  So what the hardware limits is how *smooth* a fight
looks, and never how *fast* it is.

**The number of machines on screen at once is the only thing the hardware
really cares about.**  Three of them close in costs five times what an empty
plain costs to draw, and the two milliseconds a tick are theirs as well.
So the campaign varies **what** they are and **what they want** rather than
piling on more of them: there are never more than three, and a sector that
sends Scouts round you while Drones come straight in is a harder sector than
one that parks three Heavies in front of the gun, in the one way that
matters to a Z80.

The **viewport** is the other half of it.  You are looking out of a tank,
through a slit 96 by 120 -- three fifths of the screen each way, a little
over a third of its area.  Everything round it is hull, put into each of the
two buffers when a sector begins and never touched again.  The game looks
more like itself for it, and draws a third of the pixels.

The hull is a picture, drawn in Aseprite and kept as 740 bytes: its left
half, packed, which is reflected to make the right.  So it is the same on
both sides, and the dashboard is laid out to suit -- two pieces of glass, the
score and the hull on the left one and the scanner on the right, with what
the orders count in a window between them, under the sights, where the eye
already is.  The game only ever writes on that glass, which is black, so
nothing it writes has to know what the picture looks like.

## How hard it is, and how that was set

The machines used to turn the wrong way -- away from you, unless they were
already pointing straight at you -- and a game with that fault in it is not
a hard one.  With it put right, everything about their guns had to be set
again, and it was set against scripted players, because there was nobody
else to hand: one that sits still, one that drives in circles and never
fires, and one that turns to the nearest machine and fires when it is lined
up, either at once or half a second behind what it sees.

What those said, with the figures as they now stand, over eight games each:
sitting still in the first sector is fatal in nine seconds; the quick one
clears the first sector, the second and the fifth eight times in eight; the
one half a second slow clears the first twice in eight and the second twice.
The shape is the one that was wanted -- stand still and die, keep moving and
live, shoot straight and win -- but the slow one says the second sector may
already be too much for somebody new, and a script is not a person.

Nor is it a fine gauge.  The build before this one scored six in eight where
that says eight, and none where it says two.  Between the two there is a
build that is the same game as the older one, tick for tick, and only costs
less to run -- and it scored seven and two.  A cheaper tick moves where the
frames fall, a script that looks every fifth frame meets a different moment,
and a game that turns on one shell turns the other way.  A game or two in
eight is what the scripts cannot tell apart.

Making the machines solid to each other moved it a little the hard way:
three Tanks that used to arrive in a heap, where one line of fire did for
all of them, now stand in a row, and the quick player used to clear the
second sector eight times in eight.  Nothing was changed to make up for it.
What the scripts die of is a machine's first shell -- making Tanks and
Heavies wait longer between shells changed not one game -- so the figure
that matters most is how long a machine that has just come in holds its
fire, `FIRSTSHOT`; then the table of machines in `game/enemy.asm`: how close
each kind stands, how fast it goes.
