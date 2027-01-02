"""Turns Carnegie Mellon recordings into files the game's fighters can play (MotionMove, docs/13 "Recorded motion").

    python3 tools/motion/cmu.py FOLDER

FOLDER holds the .bvh files named in MOVES, from github.com/una-dinosauria/cmu-mocap (data/<subject>/<name>.bvh), Bruce
Hahne's conversion of the Carnegie Mellon University Graphics Lab Motion Capture Database, http://mocap.cs.cmu.edu. Free to
use, also commercially; the recordings themselves may not be sold. Writes game/motion/moves/<name>.json in a few seconds.
Needs numpy.

The first picture of each file is the man stood with his arms out, facing +z with his left at +x, which every turn is
measured from. The game's men face -z with their left at -x, so everything is turned half round.
"""
import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "../../game/motion/moves")
FPS = 30
LEG = 0.887  # metres: every man is brought to the same leg as the other recordings' man
ANKLE = 0.085
JOINTS = {"shoulder": "Arm", "elbow": "ForeArm", "wrist": "Hand", "hip": "UpLeg", "knee": "Leg", "ankle": "Foot"}
TURNS = {"pelvis": "Hips", "chest": "Spine1", "neck": "Neck", "head": "Head", "foot_l": "LeftFoot", "foot_r": "RightFoot"}

# The game's move: the recording, from which second to which, and a second when he stands with his feet on the floor.
MOVES = {
    "fall_back": {"clip": "90_18", "span": [0.3, 2.0], "stands": 0.3},
    "sit_back": {"clip": "113_08", "span": [0.7, 6.0], "stands": 0.7},
    "up_from_back": {"clip": "140_08", "span": [0.6, 6.4], "stands": 6.2},
    "up_from_front": {"clip": "140_01", "span": [0.8, 6.2], "stands": 6.0},
    # The referee, fight night and the gym (WalkMotion, D618).
    "walk": {"clip": "82_11", "span": [2.6, 3.8], "stands": 5.6, "cycle": True},
    "jog": {"clip": "35_17", "span": [0.3, 1.0], "stands": 0.35, "cycle": True},
    "stand_about": {"clip": "139_02", "span": [0.2, 7.7], "stands": 1.0},
    "hands_on_hips": {"clip": "137_28", "span": [16.5, 24.5], "stands": 19.0},
    "crouch_ready": {"clip": "140_06", "span": [1.5, 13.5], "stands": 1.0},
    "sit_down": {"clip": "113_15", "span": [0.9, 6.4], "stands": 1.0},
    "sit_rest": {"clip": "23_09", "span": [0.1, 4.5], "stands": 1.0},
    "kneel": {"clip": "23_03", "span": [0.0, 5.8], "stands": 5.4},
    "tend": {"clip": "22_09", "span": [0.1, 4.5], "stands": 0.2},
    "arms_up": {"clip": "41_10", "span": [14.3, 16.7], "stands": 14.3},
    "wave_off": {"clip": "14_24", "span": [12.0, 15.0], "stands": 13.0},
    "punt": {"clip": "11_01", "span": [2.7, 4.6], "stands": 1.5},  # A ball kicked: the kick at a downed man's head (D619).
    "overhead_press": {"clip": "79_93", "span": [0.9, 9.3], "stands": 1.0},
}


def load(path):
    lines = open(path).read().split("\n")
    joints, stack, i, channels = [], [], 0, 0
    while True:
        w = lines[i].split()
        i += 1
        if not w:
            continue
        if w[0] in ("ROOT", "JOINT", "End"):
            name = w[1] if w[0] != "End" else joints[stack[-1]]["name"] + "_end"
            joints.append({"name": name, "parent": stack[-1] if stack else -1, "channels": []})
        elif w[0] == "{":
            stack.append(len(joints) - 1)
        elif w[0] == "}":
            stack.pop()
        elif w[0] == "OFFSET":
            joints[stack[-1]]["offset"] = np.array([float(v) for v in w[1:]])
        elif w[0] == "CHANNELS":
            joints[stack[-1]]["channels"] = [(c, channels + n) for n, c in enumerate(w[2:])]
            channels += len(w) - 2
        elif w[0] == "MOTION":
            break
    count, step = int(lines[i].split()[1]), float(lines[i + 1].split()[2])
    rows = [[float(v) for v in l.split()] for l in lines[i + 2:i + 2 + count] if l.strip()]
    return joints, np.array(rows), step


def placed(joints, rows):
    """Every joint's place and turn (a matrix) in the room, picture by picture."""
    n = len(rows)
    place, turn = np.zeros((n, len(joints), 3)), np.zeros((n, len(joints), 3, 3))
    for k, j in enumerate(joints):
        t, r = np.tile(j["offset"], (n, 1)), np.tile(np.eye(3), (n, 1, 1))
        for name, c in j["channels"]:
            if name.endswith("position"):
                t[:, "XYZ".index(name[0])] = rows[:, c]
                continue
            a = np.radians(rows[:, c])
            m = np.tile(np.eye(3), (n, 1, 1))
            u, w = {"X": (1, 2), "Y": (2, 0), "Z": (0, 1)}[name[0]]
            m[:, u, u] = m[:, w, w] = np.cos(a)
            m[:, u, w], m[:, w, u] = -np.sin(a), np.sin(a)
            r = r @ m
        p = j["parent"]
        place[:, k] = t if p < 0 else place[:, p] + np.einsum("nij,nj->ni", turn[:, p], t)
        turn[:, k] = r if p < 0 else turn[:, p] @ r
    return place, turn


def quaternions(m):
    """Matrices as quaternions (x, y, z, w), each the short way from the one before."""
    out = np.zeros((len(m), 4))
    for n, r in enumerate(m):
        k = np.array([[r[0, 0] - r[1, 1] - r[2, 2], 0, 0, 0], [r[0, 1] + r[1, 0], r[1, 1] - r[0, 0] - r[2, 2], 0, 0],
                      [r[0, 2] + r[2, 0], r[1, 2] + r[2, 1], r[2, 2] - r[0, 0] - r[1, 1], 0],
                      [r[2, 1] - r[1, 2], r[0, 2] - r[2, 0], r[1, 0] - r[0, 1], r[0, 0] + r[1, 1] + r[2, 2]]]) / 3
        out[n] = np.linalg.eigh(k)[1][:, -1]  # eigh reads the lower half
        if n and (out[n] * out[n - 1]).sum() < 0:
            out[n] *= -1
    return out


def cycle(place, turn, at, extra):
    """Two steps of a walk as a loop on the spot, heading for -z: the pictures from the first to the one most like it
    `extra` pictures or so later, drift taken out. Returns them, and how far (metres) the two steps went."""
    flat = np.array([1.0, 0, 1.0])
    shape = place - place[:, :1] * flat
    last = len(place) - 1
    off = [np.linalg.norm(shape[k] - shape[0], axis=1).sum() + np.linalg.norm((shape[k] - shape[k - 1]) - (shape[1] - shape[0]), axis=1).sum()
           for k in range(last - 2 * extra, last + 1)]
    n = last - 2 * extra + int(np.argmin(off))
    went = (place[n, 0] - place[0, 0]) * flat
    way = went / np.linalg.norm(went)
    round_ = np.array([[-way[2], 0, way[0]], [0, 1, 0], [-way[0], 0, -way[2]]])  # way onto -z
    share = np.arange(n)[:, None, None] / n
    middle = place[:n, 0].mean(axis=0) * flat - went * (n - 1) / n / 2
    moved = place[:n] - middle - went * share
    gap = (shape[n] - shape[0])[None]  # What's left where it joins, spread over the whole loop.
    return (moved - gap * (share - 0.5)) @ round_.T, round_ @ turn[:n], float(np.linalg.norm(went))


def main():
    for name, m in MOVES.items():
        joints, rows, step = load(os.path.join(sys.argv[1], m["clip"] + ".bvh"))
        at = {j["name"]: k for k, j in enumerate(joints)}
        rest, still = placed(joints, rows[:1])
        bone = lambda a, b: np.linalg.norm(rest[0, at[a]] - rest[0, at[b]])
        grow = LEG / (bone("LeftUpLeg", "LeftLeg") + bone("LeftLeg", "LeftFoot"))
        a, z = m["span"]
        spare = 6 if m.get("cycle") else 0
        z += spare / FPS
        pictures = np.clip(1 + np.round((a + np.arange(int((z - a) * FPS) + 1) / FPS) / step).astype(int), 1, len(rows) - 1)
        place, turn = placed(joints, rows[pictures])
        stood = placed(joints, rows[[1 + int(m["stands"] / step)]])[0][0]
        floor = (stood[at["LeftFoot"], 1] + stood[at["RightFoot"], 1]) / 2 * grow - ANKLE
        if spare:  # Nobody stands still in a run: the floor is under the lowest foot.
            floor = place[:, [at["LeftFoot"], at["RightFoot"]], 1].min() * grow - ANKLE
        place = place * grow - [0, floor, 0]
        place = (place - [place[0, 0, 0], 0, place[0, 0, 2]]) * [-1, 1, -1]
        stride = 0.0
        if spare:  # (The turns are about the recording's axes, half round from the places'.)
            half = np.diag([-1.0, 1, -1])
            place, turn, stride = cycle(place, half @ turn, at, spare)
            turn = half @ turn
        man = {"pelvis_at": (place[:, at["LeftUpLeg"]] + place[:, at["RightUpLeg"]]) / 2}
        for key, joint in TURNS.items():
            man[key] = quaternions(turn[:, at[joint]] @ still[0, at[joint]].T) * [-1, 1, -1, 1]
        for side, long in (("l", "Left"), ("r", "Right")):
            for key, joint in JOINTS.items():
                man[key + "_" + side] = place[:, at[long + joint]]
        size = {"hips": LEG + ANKLE, "ankle": ANKLE, "arm": (bone("LeftArm", "LeftForeArm") + bone("LeftForeArm", "LeftHand")) * grow, "leg": LEG}
        out = {"clip": "cmu " + m["clip"], "fps": FPS, "pictures": len(place), "loop": spare > 0,
               "size": {k: round(float(v), 4) for k, v in size.items()}, "men": [{k: np.round(v, 4).tolist() for k, v in man.items()}]}
        if spare:
            out["stride"] = round(stride, 4)
        with open(os.path.join(OUT, name + ".json"), "w") as f:
            json.dump(out, f, separators=(",", ":"))
        print("%-16s %3d pictures, grown %.4f, lowest hips %.3f, arm %.3f" % (name, len(place), grow, man["pelvis_at"][:, 1].min(), size["arm"]))


main()
