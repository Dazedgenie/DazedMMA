# Where the recorded motion comes from

- `moves/*.json`, except the ones below: from **Booca All Sports** by Marco Hildebrand, https://github.com/marcohildebrandmh-ops/booca-all-sports,
  [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Cut, turned round and thinned to 30 pictures a second by
  `tools/motion/booca.py`. The game's credits must name it.
- `moves/fall_back`, `sit_back`, `up_from_back`, `up_from_front` (clips 90_18, 113_08, 140_08, 140_01), `walk`, `jog`, `stand_about`, `hands_on_hips`, `crouch_ready`, `sit_down`,
  `sit_rest`, `kneel`, `tend`, `arms_up`, `wave_off`, `overhead_press`, `punt` (82_11, 35_17, 139_02, 137_28, 140_06, 113_15, 23_09,
  23_03, 22_09, 41_10, 14_24, 79_93, 11_01) and `takes.json`: from the Carnegie Mellon University Graphics Lab Motion Capture Database, http://mocap.cs.cmu.edu, created with
  funding from NSF EIA-0196217. Free to use, also commercially; the recordings themselves
  may not be sold on. `takes.json` was cut for an earlier project of the studio's, the moves by `tools/motion/cmu.py`
  from Bruce Hahne's BVH conversion.
