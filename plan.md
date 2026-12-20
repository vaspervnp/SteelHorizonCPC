# What is left

Where the game stands, and what is worth doing next.  Figures marked
**measured** came off a headless 4MHz CPC; the rest are estimates and are
marked as such.

A frame today costs **80415 microseconds** -- 12.4 a second -- when the
sector is quiet, and **179702**, 5.6 a second, with three machines in view
and one of them close.  The game logic is about one millisecond in either
case; everything else is drawing.

**The busy figure is the one that matters.**  It is less than half the quiet
one, and it arrives exactly when the player most needs the frame rate: with
machines closing on them.  Drawing three solids up close is 95 milliseconds
of the 132 that `SCENE` costs there, and nothing else in the breakdown moves
at all between the two scenes.  So the list below is ordered by what it does
to the busy frame, not the quiet one.

---

## Speed

Because the flip waits for the flyback, the frame rate can only be 50
divided by a whole number: 16.7, 12.5, 10, 8.3, and so on.  Work that does
not cross one of those thresholds buys nothing visible at all.

The quiet frame does 65ms of work and so lands on four PAL frames; **getting
it under 60ms would jump straight to 16.7 a second**, and the first three
items below come to roughly that between them.

The busy frame does 163ms and lands on nine.  There the thresholds are far
apart -- 160ms, then 140, then 120 -- so it needs real reductions rather
than a few microseconds, and only the items that cut *drawing* touch it:
**1**, **3** and **7**.  Those three are the plan.  The rest are worth doing
on their own merits but will not change what the player feels when three
machines come at them.

### 1. Share the projection between vertices on the same corner

The catalogue is footprints and heights: a box is four corners and two
heights, not eight unrelated vertices.  Both vertices on a corner have the
same `vx` and `vz`, so they share the depth normalisation *and* the
horizontal divide; only the vertical one differs.

For a box that is `4 x (PROJZ + one divide) + 8 x one divide` instead of
`8 x PROJXY` -- about **27% off the per-vertex cost**, which is the largest
single item in `SCENE` and grows with every machine on screen.  Needs a per-corner pass storing `sx`, `f` and `s`,
then a vertex pass that only does the vertical.  Perhaps sixty lines.

### 2. Round after dropping the byte, not before

`PROJM` adds `1 << (s-1)` as a 24-bit constant out of `RND` before shifting.
Rounding *after* the byte is dropped needs only an eight-entry single-byte
table and costs about **46 microseconds less per divide**, near 12% of the
per-vertex cost.

It changes the answer by at most one in the last place, so `t_tables.py` and
the Python model have to change in the same commit -- the point of those
tests is that they agree byte for byte, and that must stay true.

### 3. Unroll the x-major line loop by two

Every pixel currently pays `rrc d` and a branch to work out which half of the
byte it is in.  Unrolled into an even case and an odd case, the byte to write
is one of two constants settled when the line starts, and the branch goes.
Estimated **20% off line drawing**, which is most of `SCENE` and almost all
of the gap between a quiet frame and a busy one.

### 4. Clear a wedge, not a rectangle

The clear tracks one bounding box.  A sector seen through the slit is
usually a wedge -- wide at the horizon, narrow above and below -- so the box
holds a good deal of black.  Per-row extents would be exact, but updating
them per pixel is far too dear; per *character row* (eight lines) would cost
little and recover most of it.  Estimated 3-4ms.

Low priority on the evidence: clearing is 14ms quiet and 16ms busy, so it is
not where the frame goes, and a busy frame fills the box anyway.

### 5. A combined multiply-divide for the clipper

`MULDIV` is **990 microseconds measured**: a 16x16 into 32, then 32 over 16.
Because the clipper always has `|b| <= |c|`, one loop over the bits of `a`
with a running remainder gives the same answer in sixteen iterations and
about **350 microseconds**.  It only runs on edges that cross the edge of the
slit -- a handful a frame -- so this is worth perhaps 2ms, but the routine
gets shorter as well as faster.

---

## Correctness

### 6. Clip to the near plane instead of dropping the edge

An edge with either end closer than one cell is simply not drawn.  A machine
that closes on you therefore comes apart before it reaches you, which looks
like a fault because it is one.  The fix is to interpolate the near end to
`z = NEAR` -- one divide per crossing edge, and the clipper already has the
machinery.  **This is the most visible defect in the game.**

### 7. Hidden lines

Every solid is drawn right through itself.  The catalogue already carries
face lists; with an edge-to-face table and the sign of one screen-space cross
product per face, an edge could be drawn only when a face that owns it faces
the camera.  A box loses three of its twelve edges, so it is worth maybe 25%
of the pixels -- but the real gain is that the picture stops being a thicket.
**This is one of the three that moves the busy frame**, and it is the only
one that also makes the game easier to read.
Wants an exact enough cross product; the quarter-square multiply on reduced
operands is likely sufficient and cheap.

### 8. The sector boundary is invisible

Four posts mark the corners of the battlefield and the player is silently
clamped at the edge.  Driving into an invisible wall is unpleasant.  Either a
visible line of posts along each edge, or a warning on the panel and a turn
back, as the arcade did.

---

## The game

### 9. DEFEND

Designed, not built.  It wants enemy shells to aim at something other than
you: a beacon object with its own hull points, and a flag in the machine's AI
saying what it is hunting.  Perhaps forty lines, and it makes the campaign
read as four objectives rather than three.

### 10. Machines that behave differently from each other

They differ in shape, hull, speed and worth, but all of them turn toward you
and fire when roughly facing.  The design says a Drone rams and never fires
and a Scout flanks; neither is true yet.  One byte of behaviour per type in
`ETYPE`, and three short branches in `ENEMIES`.

### 11. The Dreadnought should not simply be a big tank

It is the ninth sector and the end of the campaign.  A turret that tracks
independently of the hull, a slower and heavier shell you can see coming and
drive out of, and hull points that have to be worked at from behind.

### 12. The supply post

In the design, not in the sector: a structure that gives one hull point back,
once, and is never where you want it.  Cheap to add -- it is a scenery object
with a proximity test -- and it gives the player a reason to cross open
ground.

### 13. You cannot see what is shooting at you

An enemy shell is a single pole and almost invisible until it arrives.  It
wants a tracer, or a note on the AY when one is in the air, or both.

### 14. Pause, and a way out

No pause, and no way back to the title short of dying.

---

## Presentation

### 15. Mountains at infinity

A silhouette on the horizon costs almost nothing: being at infinity it needs
no perspective at all, so it is one polyline whose horizontal offset is
simply the camera heading, wrapped.  It would fix the real problem that an
empty plain gives you no sense of which way you are facing, and it is the
single best thing on this list for the money.  A sun or a moon by the same
trick.

### 16. Explosions out of the machine itself

A destroyed machine swells into an octahedron.  It would be better to throw
its own edges apart -- keep the projected vertices, push them outward a few
frames.  No new geometry, and it reads as the thing that was there coming to
pieces.

### 17. The engine should speak

One tone at one volume while moving.  It should rise with speed, change when
the hull is hit, and fall away when the sector is cleared.  A scanner sweep
line, too: it is three lines of code and it makes the panel look alive.

### 18. The sights should tell you something

They flash red when you are hit.  They could also mark when a machine is
lined up and in range, which is information the player currently has to
guess at.

---

## Packaging

### 19. A disc image

The binary loads at `&4000` and is entered there, which is fine for an
emulator with a quickloader and no use at all on a real machine.  It wants an
AMSDOS header and a `.dsk` with a loader.  `rasm` will write a snapshot, but
the one it produced here crashed the headless loader and so **is not
verified** -- that needs looking into rather than trusting.

### 20. Joystick, and remappable keys

Cursor keys and space only.  The CPC joystick is the same matrix read, so it
is a small change and the right one for this kind of game.

---

## Not worth doing

**Double buffering for speed.**  It is already double buffered, and it never
bought speed -- it buys a stable image.  Measured: clearing a rectangle
instead of whole rows made the frame 1.8ms *worse*, because the panel spans
the screen anyway.  Shrinking what is drawn is the only thing that helps.

**A second reciprocal table for the vertical.**  The y axis is stored five
thirds larger instead, so one focal length serves both directions, and it
costs nothing at runtime.  Leave it.

**Pitch.**  The tables do yaw only, and that is deliberate: it is what makes
a footprint free.  Pitch would break the footprint trick and roughly treble
the per-vertex cost.  A tank does not need it.  A flying game would -- and
that is a different engine, not an improvement to this one.
