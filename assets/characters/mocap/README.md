# Captured motion

The raw captures, kept apart from any character model. If the model changes, make the clips again from these.

| File | What | From |
|---|---|---|
| club_dance.json | 43 s of dancing, 30 frames a second, 33 body points (MediaPipe Pose, heavy) | "Dancer clean.mp4", 0:03 to 0:46 |
| sword_swings.json | 15 s of two-handed sword swings, same points | Our own webcam video, 2026-12-17, 0:03 to 0:18 |

Make the clips (Python with numpy):

    python tools/mocap_to_clip.py assets/characters/mocap/club_dance.json <anims folder> --body <model.glb>

The sword swings have their own tool, as the blade and grip are worked out by hand:

    python tools/mocap_sword.py <anims folder> <model.glb>

Without `--body` it uses the female body. A new model needs the same Mixamo bone names and a T-pose, facing +Z.

Before release: the dance video looks like someone's online dance lesson. Get permission or capture your own.

The fists, spell, bird and drinking clips have no tracked points: those films were too dark and blurred, so the poses were read off them by eye. They are written out in `tools/pov_clips.py`, which makes them for any body with the same bone names.
