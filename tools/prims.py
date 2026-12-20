# -*- coding: utf-8 -*-
"""The primitive catalogue: what a 3D environment is built out of.

Every primitive is described once, in half-cells, around its own origin.
Nothing here is rotated or projected -- that is what the tables are for.

A primitive has a FOOTPRINT, and the footprint is the whole trick:

  "quad"  the ground plan is a rectangle, half-sizes (hx, hz).  In camera
          space the four corners are  +-A +-B,  where

              A = hx*( cos a, sin a)      = RSC[hx][a] as it stands
              B = hz*(-sin a, cos a)      = RSC[hz][a] swapped and negated

          Both are a straight read out of RSC -- so a corner costs two adds
          and no multiply at all.

  "ngon"  the ground plan is a regular n-gon of radius r.  A regular n-gon
          turned by one heading step is the same n-gon at a different phase,
          so vertex i is simply

              (x, z) = (sin, cos) of RSC[r][(PHASE[i] - a) & 63]

          -- the sin field is x and the cos field is z.  It needs no table of
          its own, not one byte.

Each vertex is (corner, y):  `corner` indexes the footprint, `y` is the height
in half-cells, which yaw never touches.
"""
import math

ANG = 64                       # headings, 5.625 degrees apart


def ngon_phase(n):
    """Where vertex i of a regular n-gon sits, in heading steps."""
    return [int(round(i * ANG / n)) % ANG for i in range(n)]


def ngon_err(n):
    """Worst phase error of that n-gon, in degrees.  0 when n divides 64."""
    return max(abs(i * ANG / n - round(i * ANG / n)) for i in range(n)) * 360.0 / ANG


class Prim:
    def __init__(self, name, foot, verts, edges, faces, note=""):
        self.name, self.foot = name, foot
        self.verts = verts         # [(corner, y)]
        self.edges = edges         # [(a, b)]
        self.faces = faces         # [[v, ...]] wound anticlockwise seen outside
        self.note = note

    @property
    def ncorner(self):
        return max(v[0] for v in self.verts) + 1

    def __repr__(self):
        return "<%s %dv %de %df>" % (self.name, len(self.verts),
                                     len(self.edges), len(self.faces))


def _box_edges(lo, hi):
    """lo/hi are the four bottom and four top vertex indices, in order."""
    e = []
    for i in range(4):
        e.append((lo[i], lo[(i + 1) % 4]))
        e.append((hi[i], hi[(i + 1) % 4]))
        e.append((lo[i], hi[i]))
    return e


def _prism(n):
    lo = list(range(n))
    hi = list(range(n, 2 * n))
    verts = [(i, 0) for i in range(n)] + [(i, 2) for i in range(n)]
    edges = []
    for i in range(n):
        edges.append((lo[i], lo[(i + 1) % n]))
        edges.append((hi[i], hi[(i + 1) % n]))
        edges.append((lo[i], hi[i]))
    faces = [list(reversed(lo)), hi]
    for i in range(n):
        j = (i + 1) % n
        faces.append([lo[i], lo[j], hi[j], hi[i]])
    return verts, edges, faces


# corners of a quad footprint, anticlockwise from the back-left
BL, BR, FR, FL = 0, 1, 2, 3

PRIMS = [
    Prim("POLE", "quad", [(BL, 0), (BL, 2)], [(0, 1)], [],
         "one edge; fence posts, lamp posts, aerials"),

    Prim("QUAD", "quad",
         [(BL, 0), (BR, 0), (BR, 2), (BL, 2)],
         [(0, 1), (1, 2), (2, 3), (3, 0)],
         [[0, 1, 2, 3]],
         "a flat panel: walls, doors, signs, billboards"),

    Prim("FLOOR", "quad",
         [(BL, 0), (BR, 0), (FR, 0), (FL, 0)],
         [(0, 1), (1, 2), (2, 3), (3, 0)],
         [[0, 1, 2, 3]],
         "a flat slab lying down: floors, ceilings, water, pads"),

    Prim("BOX", "quad",
         [(BL, 0), (BR, 0), (FR, 0), (FL, 0),
          (BL, 2), (BR, 2), (FR, 2), (FL, 2)],
         _box_edges([0, 1, 2, 3], [4, 5, 6, 7]),
         [[3, 2, 1, 0], [4, 5, 6, 7],
          [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]],
         "the workhorse: rooms, blocks, crates, buildings"),

    Prim("WEDGE", "quad",
         [(BL, 0), (BR, 0), (FR, 0), (FL, 0), (BL, 2), (BR, 2)],
         [(0, 1), (1, 2), (2, 3), (3, 0), (0, 4), (1, 5),
          (4, 5), (4, 3), (5, 2)],
         [[3, 2, 1, 0], [0, 1, 5, 4], [4, 5, 2, 3], [1, 2, 5], [3, 0, 4]],
         "a ramp: roofs, slopes, stairs you can walk up"),

    Prim("PYR", "quad",
         [(BL, 0), (BR, 0), (FR, 0), (FL, 0), (-1, 2)],
         [(0, 1), (1, 2), (2, 3), (3, 0), (0, 4), (1, 4), (2, 4), (3, 4)],
         [[3, 2, 1, 0], [0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4]],
         "a point on a square base: roofs, spikes, tents"),

    Prim("TETRA", "quad",
         [(BL, 0), (BR, 0), (FR, 0), (-1, 2)],
         [(0, 1), (1, 2), (2, 0), (0, 3), (1, 3), (2, 3)],
         [[2, 1, 0], [0, 1, 3], [1, 2, 3], [2, 0, 3]],
         "three corners of the footprint and an apex"),

    Prim("OCTA", "ngon4", [(0, 1), (1, 1), (2, 1), (3, 1), (-1, 0), (-1, 2)],
         [(0, 1), (1, 2), (2, 3), (3, 0),
          (0, 4), (1, 4), (2, 4), (3, 4),
          (0, 5), (1, 5), (2, 5), (3, 5)],
         [[0, 1, 5], [1, 2, 5], [2, 3, 5], [3, 0, 5],
          [1, 0, 4], [2, 1, 4], [3, 2, 4], [0, 3, 4]],
         "a crystal: pickups, keys, power cells"),
]

for _n in (6, 8):
    _v, _e, _f = _prism(_n)
    PRIMS.append(Prim("PRISM%d" % _n, "ngon%d" % _n, _v, _e, _f,
                      "a %d-sided column: pillars, towers, tanks" % _n))

PRIMS.append(Prim("MAST", "quad", [(-1, 0), (-1, 2)], [(0, 1)], [],
                  "one edge on the axis: a shell in flight, a flagpole"))

BY_NAME = {p.name: p for p in PRIMS}
