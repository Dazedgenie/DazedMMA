"""Turns motions of Booca All Sports into files the game's fighters can play (MotionMove, docs/13 "Recorded motion").

    python3 tools/motion/booca.py BOOCA

BOOCA is a clone of github.com/marcohildebrandmh-ops/booca-all-sports. Its motions are CC BY 4.0 ("Booca All Sports" by
Marco Hildebrand); only its data is read here, none of its code is run or copied. Writes game/motion/moves/<name>.json for
every move in MOVES, in a few seconds. Needs numpy.

A clip is a small JSON header (pictures, 60 a second, and which of the 66 joints turn), the joints' turns as quaternions
in 16-bit numbers, and the hips' place. Every joint's turn at rest is none, and his left is +x, up +y, ahead +z. The game's
men face -z with their left at -x, so everything is turned half round.
"""
import json
import os
import struct
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "../../game/motion/moves")
FPS = 30
JOINTS = {"shoulder": "Arm", "elbow": "ForeArm", "wrist": "Hand", "hip": "UpLeg", "knee": "Leg", "ankle": "Foot"}
TURNS = {"pelvis": "Hips", "chest": "Spine2", "neck": "Neck", "head": "Head", "foot_l": "LeftFoot", "foot_r": "RightFoot"}

# The game's move: the clip, from which second to which, and the seconds that the game times itself by: `start` where the
# man begins to move, `hit` where it lands (or, for a takedown, where his hands take hold) and `down` where a man taken down
# is on the canvas. `arm` is the fist that lands.
MOVES = {
    "double_leg": {"clip": "mm_doubleleg", "pair": True, "span": [0.0, 3.3]},
    "sprawl": {"clip": "mm_sprawl", "pair": True},
    "clinch_knee": {"clip": "mm_knie", "pair": True},
    "single_leg": {"clip": "ri_einbein", "pair": True},
    "hip_throw": {"clip": "ju_ogoshi", "pair": True},
    "clinch_turn": {"clip": "bx_clinch", "pair": True},
    "ground_punches": {"clip": "mm_boden", "pair": True},
    "guard_pass": {"clip": "bj_passieren", "pair": True},
    "rear_choke": {"clip": "bj_rnc", "pair": True},
    "outside_trip": {"clip": "osoto", "pair": True},
    "leg_lift": {"clip": "ri_beinangriff", "pair": True},
    "foot_sweep": {"clip": "ka_ashibarai", "pair": True},
    "stomach_throw": {"clip": "ju_tomoe", "pair": True},
    "scissor_sweep": {"clip": "bj_schere", "pair": True},
    "bridge": {"clip": "bj_upa", "pair": True},
    "triangle": {"clip": "bj_triangel", "pair": True},
    "armbar": {"clip": "mm_armhebel", "pair": True},
    "armbar_entry": {"clip": "ju_juji", "pair": True},
    "side_hold": {"clip": "ju_kesa", "pair": True},
    "ankle_lock": {"clip": "sa_fusshebel", "pair": True},
    "kneebar": {"clip": "sa_kniehebel", "pair": True},
    "fence_drive": {"clip": "su_yorikiri", "pair": True},
    "clinch_elbow": {"clip": "mt_clinch_ellbogen", "pair": True},
    "trip": {"clip": "jj_beinstellen", "pair": True},
    "jab_cross_hook": {"clip": "boxen"},
    "jab_cross_low_kick": {"clip": "kb_kombi"},
    "bag_hooks": {"clip": "r101bf_haken"},
    "roundhouse": {"clip": "mt_rundtritt"},
    "uppercut": {"clip": "aufwaertshaken"},
    "liver_hook": {"clip": "leberhaken"},
    "body_punches": {"clip": "bx_koerper"},
    "uppercuts": {"clip": "bx_aufwaerts"},
    "high_cover": {"clip": "bx_deckung"},
    "parry": {"clip": "bx_parade"},
    "weave": {"clip": "pendeln"},
    "slip_counter": {"clip": "bx_konter"},
    "superman": {"clip": "mm_superman"},
    "elbow": {"clip": "mt_ellbogen"},
    "straight_knee": {"clip": "mt_knie"},
    "low_kick": {"clip": "mt_lowkick"},
    "teep": {"clip": "mt_teep"},
    "push_kick": {"clip": "mu_teep"},
    "shin_block": {"clip": "mt_block"},
    "high_kick": {"clip": "kb_highkick"},
}


def mul(a, b):
    ax, ay, az, aw = np.moveaxis(a, -1, 0)
    bx, by, bz, bw = np.moveaxis(b, -1, 0)
    return np.stack([aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx,
                     aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz], -1)


def turned(q, v):
    u, w = q[..., :3], q[..., 3:]
    t = 2 * np.cross(u, np.broadcast_to(v, u.shape))
    return v + w * t + np.cross(u, t)


class Skeleton:
    def __init__(self, glb):
        b = open(glb, "rb").read()
        nodes = json.loads(b[20:20 + struct.unpack("<I", b[12:16])[0]])["nodes"][:66]
        self.names = [x["name"][2:] for x in nodes]
        self.at = {n: i for i, n in enumerate(self.names)}
        self.off = np.array([x["translation"] for x in nodes], float)
        self.parent = [-1] * len(nodes)
        for i, x in enumerate(nodes):
            for c in x.get("children", []):
                if c < len(nodes):
                    self.parent[c] = i
        self.order = []
        while len(self.order) < len(nodes):
            self.order += [i for i in range(len(nodes)) if i not in self.order and (self.parent[i] < 0 or self.parent[i] in self.order)]
        self.rest = np.zeros((len(nodes), 3))
        for i in self.order:
            self.rest[i] = self.off[i] + (self.rest[self.parent[i]] if self.parent[i] >= 0 else 0)


def read(path, sk):
    """Every joint's place and turn in the room, over the clip."""
    b = open(path, "rb").read()
    size = struct.unpack("<I", b[:4])[0]
    h = json.loads(b[4:4 + size])
    n, o = h["n"], 4 + size
    q = np.zeros((n, len(sk.names), 4))
    k = len(h["frei"])
    q[:, h["frei"]] = np.frombuffer(b, "<i2", n * k * 4, o).reshape(n, k, 4) / 32767
    o += n * k * 8
    m = len(h["fest"])
    if m:
        q[:, h["fest"]] = np.frombuffer(b, "<i2", m * 4, o).reshape(1, m, 4) / 32767
    o += m * 8
    o += (-(o - 4 - size)) % 4
    root = np.frombuffer(b, "<f4", n * 3, o).reshape(n, 3).astype(float)
    q /= np.maximum(np.linalg.norm(q, axis=-1, keepdims=True), 1e-9)
    place, turn = np.zeros((n, len(sk.names), 3)), np.zeros_like(q)
    for i in sk.order:
        p = sk.parent[i]
        turn[:, i] = q[:, i] if p < 0 else mul(turn[:, p], q[:, i])
        place[:, i] = root if p < 0 else place[:, p] + turned(turn[:, p], sk.off[i])
    return h, place, turn


def man(path, sk, pictures):
    h, place, turn = read(path, sk)
    round_ = np.array([-1.0, 1.0, -1.0])
    place, turn = place[pictures] * round_, turn[pictures] * [-1, 1, -1, 1]
    at = lambda name: place[:, sk.at[name]]
    out = {"pelvis_at": (at("LeftUpLeg") + at("RightUpLeg")) / 2}
    for key, bone in TURNS.items():
        out[key] = turn[:, sk.at[bone]].copy()
        for i in range(1, len(pictures)):  # The short way from each picture to the next.
            if (out[key][i] * out[key][i - 1]).sum() < 0:
                out[key][i] *= -1
    for side, long in (("l", "Left"), ("r", "Right")):
        for key, bone in JOINTS.items():
            out[key + "_" + side] = at(long + bone)
    return h, {k: np.round(v, 4).tolist() for k, v in out.items()}


def main():
    booca = sys.argv[1]
    sk = Skeleton(os.path.join(booca, "app/a/muskel/muskel.glb"))
    rest = lambda n: sk.rest[sk.at[n]]
    size = {"hips": (rest("LeftUpLeg")[1]), "ankle": rest("LeftFoot")[1],
            "arm": np.linalg.norm(rest("LeftArm") - rest("LeftForeArm")) + np.linalg.norm(rest("LeftForeArm") - rest("LeftHand")),
            "leg": np.linalg.norm(rest("LeftUpLeg") - rest("LeftLeg")) + np.linalg.norm(rest("LeftLeg") - rest("LeftFoot"))}
    size = {k: round(float(v), 4) for k, v in size.items()}
    print("their man:", size)
    for name, m in MOVES.items():
        clip = os.path.join(booca, "app/a/clips", m["clip"])
        h = read(clip + ".bin", sk)[0]
        last = (h["n"] - 1) / h["fps"]
        a, z = m.get("span", [0.0, last])
        pictures = np.clip(np.round(np.arange(int((min(z, last) - a) * FPS) + 1) / FPS * h["fps"] + a * h["fps"]).astype(int), 0, h["n"] - 1)
        men = [man(clip + p + ".bin", sk, pictures)[1] for p in (["", "_b"] if m.get("pair") else [""])]
        out = {"clip": m["clip"], "fps": FPS, "pictures": len(pictures), "loop": bool(h.get("kreis")), "size": size, "men": men}
        out.update({k: m[k] for k in ("start", "hit", "down", "arm") if k in m})
        with open(os.path.join(OUT, name + ".json"), "w") as f:
            json.dump(out, f, separators=(",", ":"))
        print("%-20s %3d pictures, %.2f s%s, phases %s contact %s" % (name, len(pictures), last, " round" if out["loop"] else "", h.get("phasen"), h.get("kontakt") or h.get("treffer")))


main()
