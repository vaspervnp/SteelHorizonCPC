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
point.

## The machines

| | shape | hull | what it does | worth |
| --- | --- | --- | --- | --- |
| **Scout** | six-sided column | 1 | fast; circles you, and fires seldom | 100 |
| **Tank** | box | 1 | closes to three cells, faces you, and trades | 200 |
| **Drone** | octahedron | 1 | fastest of all; never fires -- it rams | 200 |
| **Heavy** | wide box | 3 | slow; stands off at five cells and fires quickly | 500 |
| **Dreadnought** | eight-sided tower with a turret | 6 | see below | 2000 |

A Scout comes straight in from a distance and then steers for a point abeam
of you, which is a circle: it is never where the gun is pointing.  A Drone
does not shoot at all.  It comes at you, it is faster than you are until you
have bought an engine, and when it arrives it costs you a hull point and
itself -- and a Drone that dies on your hull pays nothing.  Shoot it first.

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
which has five hull points and cannot move, and the panel shows how it is
doing.  You are the only thing in the sector that can stand between.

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
destroyed the next comes in eight cells away.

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

## The scoring

| | |
| --- | --- |
| a machine destroyed | as the table above |
| the objective met | 1000 |
| each hull point still on you | 250 |
| each second left on a timed sector | 10 |
| no damage taken at all | 1000 |

## What you are told

The **sights** are white, turn red when something has got through, and
change colour and gain four corner marks when a machine is lined up and
inside the reach of your shell.  The **scanner** has a sweep and a dot for
every machine in range.  The **engine** note rises with your speed and goes
rough on your last hull point; there is a **warning tone** for as long as an
enemy shell is in the air, and enemy shells are solid things in their own
colour that you can watch come in.  A destroyed machine comes apart into its
own edges.

## The controls

```
    left / right      turn                    the stick does all of this
    up / down         drive, reverse          as well, and its button fires
    space             fire
    P                 pause
    ESC               give the sector up

At the base, up and down pick a line and fire buys it; the last line is
LAUNCH, which takes you to the next sector.
```

## What the machine can afford

Measured on a 4MHz CPC in mode 0, over three fixed scenes: open ground at
the start of a sector, the middle of the field looking across its cover, and
three machines in front of the gun with one of them close.

| microseconds | open ground | the field | three machines |
| --- | --- | --- | --- |
| the keys and the stick | 368 | 377 | 368 |
| the game, every tick of it | 495 | 1061 | 1573 |
| the mountains and the fence | 1418 | 1442 | 1391 |
| the world, into a list of lines | 4441 | 19004 | 35498 |
| clearing what was drawn | 2017 | 7851 | 10466 |
| drawing the list | 1608 | 10905 | 12576 |
| sights, panel, scanner | 1675 | 1699 | 2970 |
| **work in a frame** | **12083** | **42400** | **64903** |
| **frames a second** | **50** | **23.6** | **15.4** |

The game itself -- three machines choosing where to go, moving, firing, the
shells flying and striking, the scoring, the sound -- costs about **half a
millisecond a tick**, because every heading it needs is one read of
`RSC` and every bearing is the sign of a single byte multiply.  The frame is
drawing, and nothing else.

Two things follow from that, and they set the shape of the design.

**The game does not run at the speed of the picture.**  It runs on a clock:
fifty ticks a second, counted by the interrupt, and each frame plays as many
ticks as the frame before it took to draw.  A shell crosses the plain in the
same time on open ground at fifty frames a second as it does at fifteen with
three machines up.  So what the hardware limits is how *smooth* a fight
looks, and never how *fast* it is -- and a tick being cheap is what makes
that affordable: at fifteen frames a second there are three or four ticks in
a frame, and together they cost a millisecond and a half.

**The number of machines on screen at once is the only thing the hardware
really cares about.**  Three of them close in costs five times what an empty
plain costs.  So the campaign varies **what** they are and **what they
want** rather than piling on more of them: there are never more than three,
and a sector that sends Scouts round you while Drones come straight in is a
harder sector than one that parks three Heavies in front of the gun, in the
one way that matters to a Z80.

The **viewport** is the other half of it.  You are looking out of a tank,
through a slit 96 by 120 -- three fifths of the screen each way, a little
over a third of its area.  Everything round it is hull, drawn once into each
of the two buffers when a sector begins and never touched again.  The game
looks more like itself for it, and draws a third of the pixels.
