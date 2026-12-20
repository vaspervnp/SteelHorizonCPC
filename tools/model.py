# -*- coding: utf-8 -*-
"""The float answer, so the tables can be marked against something.

Nothing here runs on a CPC.  It is the geometry written the obvious way, in
floating point, and `t_tables.py` checks that the integer path the Z80 walks
lands on the same pixel.
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import prims                                                   # noqa: E402
from gen3d import ANG, CELL, HALF, MODES                       # noqa: E402


def to_camera(p, cam, yaw):
    """World point -> camera space, in world units.  Yaw only."""
    t = 2.0 * math.pi * yaw / ANG
    c, s = math.cos(t), math.sin(t)
    dx, dy, dz = p[0] - cam[0], p[1] - cam[1], p[2] - cam[2]
    return (dx * c - dz * s, dy, dx * s + dz * c)


def project(v, mode=1):
    M = MODES[mode]
    if v[2] <= 0:
        return None
    return (M["cx"] + M["focal"] * v[0] / v[2],
            M["cy"] - M["focal"] * v[1] / v[2])


def footprint(prim, hx, hz, yaw):
    """The corners of a primitive's ground plan in camera space, in units."""
    t = 2.0 * math.pi * yaw / ANG
    c, s = math.cos(t), math.sin(t)
    if prim.foot == "quad":
        ax, az = hx * HALF * c, hx * HALF * s
        bx, bz = -hz * HALF * s, hz * HALF * c
        return [(-ax + bx, -az + bz), (ax + bx, az + bz),
                (ax - bx, az - bz), (-ax - bx, -az - bz)]
    n = int(prim.foot[4:])
    out = []
    for ph in prims.ngon_phase(n):
        u = 2.0 * math.pi * ((ph - yaw) % ANG) / ANG
        out.append((hx * HALF * math.sin(u), hx * HALF * math.cos(u)))
    return out


def vertices(prim, obj, hx, hz, cam, yaw):
    """Every vertex of one placed primitive, in camera space, in units."""
    ox, oy, oz = to_camera(obj, cam, yaw)
    foot = footprint(prim, hx, hz, yaw)
    out = []
    for corner, y in prim.verts:
        fx, fz = (0.0, 0.0) if corner == -1 else foot[corner]
        out.append((ox + fx, oy + y * HALF, oz + fz))
    return out
