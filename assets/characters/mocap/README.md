# Captured motion

The raw captures, kept apart from any character model. If the model changes, make the clips again from these.

| File | What | From |
|---|---|---|
| club_dance.json | 43 s of dancing, 30 frames a second, 33 body points (MediaPipe Pose, heavy) | "Dancer clean.mp4", 0:03 to 0:46 |

Make the clips (Python with numpy):

    python tools/mocap_to_clip.py assets/characters/mocap/club_dance.json <anims folder> --body <model.glb>

Without `--body` it uses the female body. A new model needs the same Mixamo bone names and a T-pose, facing +Z.

Before release: the video looks like someone's online dance lesson. Get permission or capture your own.
