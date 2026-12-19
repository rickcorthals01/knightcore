# Clothes art: how we make them, and what we learned

The art side of GDD §44. The tool is `tools/make_clothes.py` (run: `blender -b --factory-startup -P tools/make_clothes.py`,
then Godot `--import`). Design pictures and Meshy originals are in `assets/characters/clothes/originals/`.
Pictures: `scenes/tests/glove_shots.tscn -- <folder>` and `helm_shots.tscn`.

## The steps for a new piece

1. **Design picture first**, in the PS2 style (Meshy text-to-image, nano-banana-2-1, 4 credits). Ask for: "PlayStation 2
   game model from 2001, very low-poly and edgy, sharp angular facets, small blurry low-resolution texture,
   less detail". The first try is usually too detailed: an edit pass ("redraw this as...") fixes it.
2. **Then pick how to build it:**
   - **Hard, one-piece things** (helmets, hats, buckles): Meshy image-to-3D (smart topology, about 3,000 faces,
     texture meshy-n1), fitted over the body part and put on one bone (`FITTED` in the tool). Texture shrunk to
     128 px, nearest filter.
   - **Gloves: built from blocks, one per bone** (`build_glove`): a box per finger segment, plates on the back
     of the hand, an eight-sided cuff. Free, and the fingers bend.
   - **Shirts and boots: built from rings measured around the body** (`build_tube`): each ring follows the body
     at its height (per angle, the 92nd percentile distance from the bone's axis, plus a gap) and is weighted to
     the bones there, so the tube bends with the spine or the ankle. Torn edges: every other point of the last
     ring hangs lower. A boot is a shaft, a folded-over rim, a strap ring, foot rings and a toe cap.
3. Pictures in the game, close and in first person, and compare with the design.

## Lessons

- **Meshy free plan:** a model can only be downloaded with an *extra* download (we had one; the crusader
  helmet used it). The "10 downloads a month" only count on a paid plan. Check `get_balance` before building
  anything that must be downloaded.
- **Meshy guesses the back** from one front picture: the Energy Knight helmet came out with a hole in the back.
  Give it a picture of the back too (multi-image).
- **Ask for what must stay closed:** "no eye slit anywhere but the E" etc. It adds openings on its own.
- **Recolouring a picture by script looks flat.** Meshy's image edit ("change only the colour of...") keeps the
  painted detail; it is worth 4 credits.
- **Cut from the body's own hand, gloves look lumpy and noisy**, even made low-poly: the body is too smooth and
  detailed for the PS2 look. Simple blocks per bone, like PS2 games did it, look right at once.
- **Measure, don't guess:** the first block cuff was sized from the hand and disappeared inside the forearm.
  Sizes now come from the body (`arm_radius`: the 90th percentile distance from the bone's axis).
- **The woman's arm weights are wrong in her file** (Godot fixes them with `_fix_arm_weights`). In Blender, choose
  body parts by position, not by weights. Built pieces (names ending in `_built`) are weighted right already,
  so Godot skips the fix for them.
- **Overlap finger blocks** (18% back, 12% forward) so a bent finger shows no gap.
- **Start the hand block inside the cuff**, or wrist skin shows between them.
- **Flat colour per face with a dark outline in the atlas cell** reads as separate plates; small noise on top
  gives the painted PS2 look. 64 px atlas, 16 px cell per part.
- **Swapping gloves:** a piece hidden under another layer must show again once that layer comes off, also in
  first person (fixed in `_update_hidden`).
- Close-up pictures: put the camera on the outside of the arm (away from the body), or it ends up inside the
  body.
- **Clothes must be matte.** With the body's roughness, flat faces mirrored the blue sky: beige linen looked
  grey-blue and brown boots navy. Garments now render with roughness 1 and little specular.
- **A separate sole slab looked like a platform.** Colouring the bottom faces of the foot rings dark reads as
  a sole and follows the foot.
- **Sleeves are measured on the arm only** (points outside the shoulder joint), or the chest beside them makes
  big shoulder pads.
- **Beige is weak under the test room's blue light.** Pick warmer, lighter colours than the design picture.
- Sleeves have to reach the elbow: the body's "chest" region (hidden under a shirt) includes the whole upper arm.
