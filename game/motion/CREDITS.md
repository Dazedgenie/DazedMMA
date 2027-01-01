# Where the recorded motion comes from

- `moves/*.json`, except the four below: from **Booca All Sports** by Marco Hildebrand, https://github.com/marcohildebrandmh-ops/booca-all-sports,
  [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Cut, turned round and thinned to 30 pictures a second by
  `tools/motion/booca.py`. The game's credits must name it.
- `moves/fall_back`, `sit_back`, `up_from_back`, `up_from_front` (clips 90_18, 113_08, 140_08, 140_01) and `takes.json`: from the Carnegie Mellon University Graphics Lab Motion Capture Database, http://mocap.cs.cmu.edu, created with
  funding from NSF EIA-0196217. Free to use, also commercially; the recordings themselves
  may not be sold on. `takes.json` was cut for an earlier project of the studio's, the four moves by `tools/motion/cmu.py`
  from Bruce Hahne's BVH conversion.
