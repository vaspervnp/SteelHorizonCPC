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

One mission is one sector: a bounded plain, its own scatter of cover, its own
mix of machines, one objective.  Clear it and you fly out with whatever
salvage you earned.  At the base you spend it.  Then the next sector, which
is worse.

## The machines

| | shape | hull | speed | gun | worth |
| --- | --- | --- | --- | --- | --- |
| **Scout** | six-sided column | 1 | fast | rarely fires | 100 |
| **Tank** | box | 1 | even | steady | 200 |
| **Drone** | octahedron, afloat | 1 | fast, wandering | none; it rams | 150 |
| **Heavy** | wide box | 3 | slow | fast | 500 |
| **Dreadnought** | eight-sided tower | 6 | crawling | heavy | 2000 |

A Scout is cheap and quick and will flank you.  A Heavy will stand and trade.
A Drone does not shoot at all -- it simply comes at you, and it is faster than
you are until you have bought an engine.  The Dreadnought appears once.

## The objectives

| | what it asks |
| --- | --- |
| **CLEAR** | destroy a given number of machines |
| **SURVIVE** | stay alive while they keep coming, for a set time |
| **HUNT** | one marked machine comes out first; kill it and withdraw |

A fourth, **DEFEND** -- a beacon that must still be standing at the end --
is designed but not built: it wants enemy shells to aim at something other
than you, which the AI does not yet do.

## The campaign

Eight sectors, then the last one.

| # | sector | objective | the column |
| --- | --- | --- | --- |
| 1 | Approach | CLEAR 3 | Tanks |
| 2 | Ridge | CLEAR 4 | Tanks and Scouts |
| 3 | Cauldron | SURVIVE 40s | a steady feed of Tanks |
| 4 | Beacon Field | CLEAR 5 | Scouts and Drones |
| 5 | Shoal | CLEAR 6 | Drones and Scouts |
| 6 | Anvil | HUNT | a Heavy, among Tanks |
| 7 | Long Dark | SURVIVE 55s | Scouts and Drones |
| 8 | The Wall | CLEAR 6 | Heavies and Tanks |
| 9 | Steel Horizon | HUNT | the Dreadnought |

## Salvage and the base

Everything you destroy pays, and what it pays is both your score and your
money: there is one number, and spending it is the cost of surviving.  A
campaign played for score is a campaign played with a weak tank.  That is the
whole economy, and it is enough.

Between sectors you are at the base.  Repair is free -- the hull comes back
full.  Upgrades are not.

| line | what it buys | I | II | III |
| --- | --- | --- | --- | --- |
| **Armour** | hull points, 2 to start | 3 | 4 | 5 |
| **Gun** | the wait between shells | fast | faster | no wait worth naming |
| **Engine** | how quickly you cross a sector, and outrun a Drone | | | |
| **Scanner** | how far the scanner sees | | | |
| **Shell** | how far and how fast a shell flies | | | |

Each level costs 500, then 1500, then 4000.

There is also a **supply post** standing in most sectors.  Drive into it and
it gives you one hull point back, once.  It is never where you want it.

## The scoring

| | |
| --- | --- |
| a machine destroyed | as the table above |
| the objective met | 1000 |
| each hull point still on you | 250 |
| each second left on a timed sector | 10 |
| no damage taken at all | 1000 |

## The controls

```
    left / right      turn
    up / down         drive, reverse
    space             fire

At the base, up and down pick a line and fire buys it; the last line is
LAUNCH, which takes you to the next sector.
```

## What the machine can afford

Measured on a 4MHz CPC in mode 0, over two fixed scenes: **quiet** is the
opening of sector one before anything has come in, **busy** is three machines
in view with one of them close.

| | quiet | busy |
| --- | --- | --- |
| the keys | 294 | 294 |
| the player | 59 | 59 |
| the machines, hunting and firing | 220 | 220 |
| the shells and the sound | 550 | 550 |
| clearing what was drawn | 13960 | 15778 |
| the world | 37687 | 132723 |
| the panel | 12508 | 12954 |
| waiting for the flyback | 15012 | 16999 |
| **all of it** | **80415, 12.4 a second** | **179702, 5.6** |

The game itself -- three machines hunting, turning, firing, the shells flying
and striking, the scoring, the sound -- costs about **one millisecond** in
either scene, because every heading it needs is one read of `RSC` and every
bearing is the sign of a single byte multiply.  The frame is drawing, and
nothing else.

That is what sets the shape of this design, and it sets it twice over.  The
number of machines *on screen at once* is the only thing the hardware really
cares about: three of them close in costs more than twice what an empty
sector costs.  So the campaign varies **what** they are and **what they
want** rather than simply piling on more of them -- and a sector that sends
three Scouts to flank you is a harder sector than one that parks three
Heavies in front of the gun, in the one way that matters to a Z80.

Two decisions got the quiet frame from 9.7 frames a second to 12.4.

The first is the **viewport**.  You are looking out of a tank, through a slit
96 by 120 -- three fifths of the screen each way, a little over a third of
its area.  Everything round it is hull, drawn once into each of the two
buffers when a sector begins and never touched again.  So the frame clears a
third of what it used to and draws a third of the pixels, and the game looks
more like itself for it.

The second is **culling before rotating, not after**.  A box test on the
distance costs twenty microseconds; the rotation costs a thousand.  Most of a
sector is out of sight most of the time, and the old code was paying full
price to find that out.

Neither helps much when the machines are close, which is the work still to
do.
