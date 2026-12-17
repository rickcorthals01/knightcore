# Meshy sources
Made 2026-12-11 with Meshy (98 credits). Task ids, so pieces can be redone or retextured.

| File | What | Meshy task |
|---|---|---|
| humblehero/reference.png | Texture reference picture (nano-banana-2) | 01a2622b-413f-776c-965a-5ef300839631 |
| — | Body shape (meshy-t2.5, 5000 faces, T-pose) | 01a2622d-a8e1-7064-8bf9-037c5425d22e |
| — | Body texture (meshy-n1) | 01a2622f-1457-714a-badb-6172a21ece52 |
| humblehero/humblehero.glb, anims/walk.glb, anims/run.glb | Rigged body (Mixamo skeleton, 1.8 m, fingers) | 01a2622f-b2c7-77f0-a584-94d43a864a26 |
| anims/idle.glb | Idle (action 0) | 01a26230-268b-705c-854b-1a1812b7de15 |
| anims/jab_left.glb | Left Jab from Guard (191) | 01a26230-27bd-7641-98ba-c0adb41dbf93 |
| anims/jab_right.glb | Right Jab from Guard (192) | 01a26230-2917-701c-abb2-c7c2d2da5178 |
| anims/slash.glb | Left Slash (97) | 01a26230-2a3d-74d1-b9df-e6d579e7be84 |
| anims/block.glb | Block1 (138) | 01a26230-2b84-74c2-aa8a-400ef00ff3e5 |
| anims/hit.glb | Hit Reaction (178) | 01a26230-2cd7-75e2-96ae-7d8b16b85b88 |
| anims/combat_idle.glb | Combat Idle (89) | 01a26230-2e3b-755b-9ff8-08fe9dddf8e7 |
| anims/chat.glb | Stand and Chat (56) | 01a26230-2fa8-707c-af7b-ec48ecd42145 |
| anims/drink.glb | Stand and Drink (342), also used for smoking | 01a26230-3112-721f-96a4-698e2185dcbc |
| anims/sit.glb | Chair Sit Idle Male (33) | 01a26230-325a-7183-9c71-f70a32d5cd9d |
| anims/stand_up.glb | Stand Up 1 (344) | 01a26230-33f9-7316-9a15-31556ab87a06 |
| anims/death.glb | Dying Backwards (189) | 01a26230-356d-7408-994f-5307da25f277 |
| hair/hair_short.glb | Short messy hair (meshy-t2, untextured) | 01a26230-5536-7106-ad0e-4dd3de82a1d4 |
| hair/hair_long.glb | Long hair | 01a26230-6029-7762-98f0-996c75b984d7 |
| hair/hair_mohawk.glb | Mohawk (has a head cap) | 01a26230-6d20-7613-9cc2-f9d933bac583 |
| hair/beard_full.glb | Full beard | 01a26230-769f-76df-b543-ce64c6ae881c |
| hair/beard_goatee.glb | Goatee | 01a26230-82a3-721c-8307-71c5f751bc70 |

## Female body (2026-12-11, 85 credits)
Pictures 30 (5 tries), shapes 15 (3 tries), texture 10, rig 6, clips 9, hair 15.

| File | What | Meshy task |
|---|---|---|
| — | Reference tries 1–4 (not used: too dwarfish, too slim, tan, doll-like) | 01a26245-79e9-7677-932b-68181659562b, 01a26246-597c-7343-a5a0-55dd5734424b, 01a26247-4c4a-7654-aa10-30ff54458544, 01a26249-a626-7099-8037-74a22221441f |
| female/reference.png | Texture reference picture, try 5 (nano-banana-2) | 01a2624c-afa6-7066-b698-7fee416c222b |
| — | Shape tries (not used: two figures; too slim) | 01a2624d-9588-769d-a9e9-c7eb4cf2dd57, 01a2624e-4682-76c1-9df9-7c542203cdd2 |
| — | Body shape, curvy (meshy-t2.5, 5000 faces, T-pose) | 01a2624f-db27-7527-85de-2a65c9fdd67c |
| — | Body texture (meshy-n1) | 01a26251-bfbd-7222-b56f-4cb5503cf6b4 |
| female/female.glb, anims/run.glb | Rigged body (Mixamo skeleton + 6 extra head bones, 1.72 m, fingers). Some arm skin was tied to the wrong hand; `CharacterModel._fix_arm_weights` repairs it on load | 01a26252-4472-75ee-b655-e5f2731cf76e |
| female/anims/walk.glb | Walking Woman (1) | 01a26252-9b84-7079-be72-ebb540cdf565 |
| female/anims/stretch.glb | Idle_03 (12): a big stretch, not used (she borrows the calm male idle) | 01a26252-9cd2-748d-a18b-5effb4981730 |
| female/anims/flirt.glb | Big Heart Gesture (27) | 01a26252-9e61-7159-85e6-861bb03d87c7 |
| hair/hair_bob.glb | Emo bob with bangs (meshy-t2, untextured) | 01a26252-653f-77e6-a658-9a78545d1238 |
| hair/hair_pigtails.glb | Messy pigtails | 01a26252-6fa9-76fa-8960-2fbe11b03986 |
| hair/hair_sleek.glb | Long sleek hair with bangs | 01a26252-7833-75ef-aaea-34638c65bb3e |

Every other clip (punches, block, sit, death...) is borrowed from the male body and retargeted on load (`CharacterModel._retarget`).

`humblehero.glb` and `female.glb` are doll versions (2026-12-17), made by `tools/make_doll_body.py`. The Meshy originals, with the built-in underwear, are in git at commit 125b57d.
