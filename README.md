# Christmas Decorations

[Watch the 20-second trailer](docs/media/ChristmasDecorations.mp4) · [Room overview](docs/media/overview.jpg) · [Repository setup](docs/SETUP.md)

![Classic, Nordic and Alpine, rendered in Godot](res/comparison.png)

Place the latest `xargon.christmas-<version>.zip` from GitHub Releases in your RetroXR data folder under `mods/` (usually `~/retroxr/mods/` on desktop). Remove earlier copies of the ZIP first. Enable Christmas Decorations in MODS and restart RetroXR.

1. Open SPAWN → Furniture. Place **Red Christmas Rug** first and **Christmas Tree** in the centre. Both use the floor placement preview.
2. Under SPAWN → Objects choose any number of Christmas Boxes. Red (medium), Green (tall), Blue (wide), Purple (large) and Orange (small) have different sizes and ribbons.
3. Open the tree's object menu. New trees start with **Classic**. Select **Classic**, **Nordic** or **Alpine** and a lighting pattern. Switching styles keeps the pattern. Each tree remembers its own settings through the room's model variant field.
4. Choose **Off** or **On** in the menu. While holding the tree, press the trigger or use Shift + left click on desktop to toggle power. The tree also accepts a remote power command.

The LEDs on every tree and light string repeat green, sky blue, red and gold. Each bulb keeps its colour across all eight programs. **Steady** is the default. Combo rotates through the other seven patterns every eight seconds. Waves travels along the branches, Sequential fills four groups in turn, Slo-glo fades groups independently, Chase lights one group at a time, Slow fade dims the whole tree and Twinkle varies the bulbs individually. Some patterns flash. Choose Steady for constant light.

## Opening presents

Aim at the bow or lid of a present such as **Christmas Box (Medium Red)**. Grab the lid and lift about 4.5 cm away from the top of the box with your hand, VR beam or desktop pointer. Release early and it reseats. When the lid comes free, a short bell melody plays. Each shuffled set includes Jingle Bells, Silent Night, Deck the Halls, We Wish You a Merry Christmas and O Christmas Tree. Consecutive presents always play different tunes. Grab the sides to carry the whole present. Each lid keeps its box name followed by **Lid**, for example **Christmas Box (Medium Red) Lid**. The open box stays empty after you take out the gift, including across saves. Throwing a sealed present never opens it. Old unopened boxes get their first draw when loaded.

Every sealed present reserves its gift. New and restored boxes check both the room and other sealed presents, including alternate formats of an album and discs of the same game. Opening a box transfers its reservation to the actual object. RetroXR creates the real object on opening, checks its bounds, then places it inside the hollow box. Library entries use your local games, music, videos and books. RetroXR supplies its native cases for disc games, music CDs and DVDs, with local artwork when available. The closed case must fit before its discs and any supported manual are seated. Install a RetroXR build with GameCase and RetroGameCase support. No game files are included. Small orange boxes favour disc games, tall green boxes favour tapes and books, wide blue boxes can fit a JAMMA board, and large purple boxes favour hardware. A compact TV uses 52% scale. Towers lie on their side. Cables and cabinets are excluded. When a category runs out, other compatible gifts take priority over duplicates. If nothing fits, the lid stays on for a later retry.

## Fireplace and mantel

![Fireplace and stockings with both plants, desktop tree, Santa, bells and presents](res/mantel.png)

Choose **Christmas Fireplace** under Furniture. It spawns on the floor. Keep the grab control down for one second until the ring fills to move the 85 kg fireplace. Place items directly on the wooden mantel or use floor placement above the exposed ledge. The native Table component carries loose objects on the mantel when you move it. Use the trigger or Fire menu to toggle the flames. Clip stockings to the mantel and pick red or green per stocking. The fireplace and stockings are separate furniture items and never appear inside presents.

**Desktop Christmas Tree** has the same Classic, Nordic and Alpine choices and eight light programs at 18% scale. **Santa Claus Doll** is under **SPAWN → Objects** and starts at 20 cm. Choose a height from 10 cm to 1 m in the object menu. **Christmas Flower** offers a red poinsettia and white edelweiss.

The round wreath, **LED Christmas Comet** and both signs (**Merry Christmas** and **Happy Holidays**) use the poster's SurfaceStick component. Aim the beam or bring either face close to a surface and release when the model previews its landing. **Christmas Bells**, **Christmas Mistletoe** and **Christmas Stocking** use the same clip as the strands. Release near a wall, ceiling or object when the green bead appears. Grab again to unclip. Toggle the comet's 34 LEDs with its trigger or menu.

## Wall decorations

All wall decorations are in **SPAWN → Furniture**. This version needs a recent RetroXR with SurfaceStick and the native VerletRope hand-grab API. No extra physics library ships in the mod.

![Holly, Frost and Brass](res/wreaths.png)

**Christmas Wreath** starts with Holly. Select Frost or Brass in its object menu. Hold the wreath up to a wall and release it like a poster. Pick it up again to move it.

![Christmas LED Garland hung from three points](res/garland.png)

**Christmas LED Garland** pairs fir branches with 30 green, sky blue, red and gold LEDs. Use the end block to switch the lights on or off and select one of eight patterns.

![Gold tinsel and multicolour string lights with two hanging spans](res/strands.png)

**Christmas LED Garland**, **Christmas Tinsel** and **Christmas String Lights** each have three metres of flexible cord. Place the green end block first like a poster. Grip the strand itself near any point in VR. On desktop click the cord, use the wheel to bring it to the surface and click again to release. A green bead shows where it will attach on a nearby static wall or ceiling within 35 cm. A gold bead marks a fixed point. Each new clip needs enough slack to reach the previous ones. The cord uses 60 intervals of 5 cm.

To move one clip, take the strand right next to that bead. Release it in open space to leave that part loose or near another surface to fix it again. Choose **Release all** on the end block to unhook the whole strand. A clip lands on a wall, a ceiling or any object in the room, the way a poster does, and travels with the object it hangs on. Delete the object and that part of the cord lets go. The floor and other upward-facing room surfaces are excluded. The LED block has the same eight programs and power controls as the tree. If the block ends up inside the wall, aim the desktop crosshair at the cord and press Tab to open the same menu beside it. Each strand uses one MultiMesh for the 30 bulbs or 60 foil sections, plus the native cable and its end block. The garland draws all 60 evergreen sprigs in one additional MultiMesh.

## Tree and floor props

| Style | Triangles with LEDs | Bulbs | With rug and five closed gifts |
| --- | ---: | ---: | ---: |
| Classic | 11,614 | 181 | 13,646 |
| Nordic | 5,504 | 83 | 7,536 |
| Alpine | 13,630 | 181 | 15,662 |

Two mesh surfaces per tree, one for the rug and two per sealed gift. Only the selected style is drawn. The bulbs share an unshaded vertex shader and cast no shadows. They do not illuminate nearby props. No per-frame script runs the LEDs. These geometry counts are independent of headset frame rate.

## Build and test

Run from the repository root with Python 3, unzip and Godot 4.7.2 on PATH.

```sh
python3 -I tests/publish_modio_test.py
python3 -I tests/release_version_test.py
python3 tools/pack_mod.py
python3 -I tests/licenses.py dist/xargon.christmas-0.3.1.zip
bash tests/run.sh dist/xargon.christmas-0.3.1.zip
```

The smoke test extracts the ZIP into a temporary project with minimal replacements for RetroMod, ModApi, XRToolsPickable, PickableHighlight, SurfaceStick, XrControllers and the gift catalog and scene persistence APIs. Standalone Godot warns about the missing native cable extension during this test. It checks scene loading, triangle budgets, independent controls, all three styles and eight patterns, and metadata restore. To test in RetroXR, mount the ZIP and check floor placement, picking, the options panel, slot reload and frame time on the target headset. The reference checkout was XargonWan/RetroXR at a774d2d45f9502367f3762eabb4433add55d0431.

The separate integration probe `tests/hanging.gd` needs the RetroXR project classes and compiled VerletRope. Run `godot --headless --fixed-fps 60 -s mods/xargon.christmas/tests/hanging.gd` from a test project containing those dependencies and the source mod. It tests pickup with CordGrab, attachment, sag, restoring points and clips, individual removal and releasing all. For a screenshot use the graphical renderer with `--resolution 1440x768` and append `-- preview`. The wreath comparison uses `tests/wreath_preview.gd` at 1560x600.

The five public-domain phrases use the Glockenspiel and Sleigh Bells presets of TimGM6mb. Baking requires NumPy, libfluidsynth3 (2.4.4) and timgm6mb-soundfont (1.3-5) on Linux. Playback and verification need no external instruments. Run `python3 tools/bake_chimes.py --check` to verify them or `python3 tools/bake_chimes.py --preview chimes.wav` to rebuild and audition all five.

The baked meshes are included. Regenerate the trees, rug and gifts with Python, NumPy and Godot.

```sh
python3 tools/firs.py
godot --headless -s tools/bake.gd -- firs
python3 tools/build_models.py
godot --headless -s tools/bake.gd
python3 tools/hanging.py
godot --headless -s tools/bake.gd -- hanging
```

In a Godot test project with the mod under mods/xargon.christmas and the host interfaces available, use `godot --resolution 1280x720 -s mods/xargon.christmas/tests/render.gd -- firs` for the comparison in /tmp. Omit `-- firs` for the three light states.

### Video previews

With a working display, FFmpeg (libx264 and drawtext) and the Debian Noto Sans fonts, run these commands from the repository root.

```sh
bash tests/run.sh dist/xargon.christmas-0.3.1.zip --clips
python3 tools/clips.py
```

Godot renders the Classic tree at 20 fps using a deterministic clock in a temporary shader copy. The preview uses dim lighting and no sun shadows. Combo samples seconds 6–18 of its 56-second cycle to show two transitions. Steady holds a constant frame. The other clips show the first six seconds of each program. Frames go to /tmp/xr-frames, video files to dist/video and the eight individual clips to dist/Christmas-Decorations-video.zip.

## Releases and credits

The workflow checks pull requests and pushes to main. On main it calculates versions from commit history, creates GitHub releases with the ZIP and notes, and optionally uploads to mod.io with the MODIO_PAT secret and MODIO_MOD_SLUG variable. A new mod.io listing starts private.

## Licensing and provenance

Christmas Decorations, including its original models and gameplay scripts, is distributed under [GNU GPL version 3](LICENSE), without warranty. Keep the licence, credits and corresponding source with redistributed copies. The installable ZIP contains the full licence, [credits](CREDITS.json), readable scenes, scripts, shader and editable mesh generators. The Python generators are offline build tools. RetroXR never needs Python to run the mod.

The mantel preview shows adaptations of **fireplace-cosy** by 1-3D.com, **Jolly Santa** by Tomato Owl, **Christmas Stocking** by Duznot and **Jingle Bells - 3December** by zhixson. These models and their textures are licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Keep the [source links, attribution and change notices](CREDITS.json) with them. The unshaded animated fire needs no dynamic lighting.

To rebuild the five adapted resources, place the four Sketchfab GLBs named in CREDITS.json in `build/sketchfab/` and check their SHA-256 values. From the repository root run `blender -b -t 2 -noaudio --python-exit-code 1 -P tools/convert_decor.py` with Blender 4.3.2 and then `godot --headless -s tools/bake_decor.gd` with Godot 4.7.2. Review and update the output hashes after rebaking as Godot generates new resource IDs.

The packaged generators rebuild 28 procedural meshes. The audit checks the five adapted resources by SHA-256. Run `python3 -I tests/licenses.py dist/xargon.christmas-0.3.1.zip --rebuild` with NumPy and Godot 4.7.2 to compare the packaged geometry, colours and materials, ignoring random local material IDs. The retired Retro tree in version 0.1.0 adapted [christmas tree 2 by Vicente Betoret Ferrero](https://sketchfab.com/3d-models/christmas-tree-2-74c67414ce21482eb7a4f67297194717) under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). It was removed in 0.1.1. Preserve the original attribution and modification notice if redistributing the historical asset.

[RetroXR](https://github.com/XargonWan/RetroXR/tree/a774d2d45f9502367f3762eabb4433add55d0431) supplies the runtime interfaces. Its GPLv3 linking exception applies only to the named Meta components in the host. The packages contain no RetroXR engine code, native extension, Godot XR Tools library, Meta SDK, font files, video encoders or other external binaries.

### Source archive and release automation

- The packaging script, publisher, two Python tests and release workflow come from [XargonWan's TARDIS XR](https://github.com/XargonWan/retroxr-mod-tardis/tree/b3b3fcd6661ade3e1da57d46c9b52f12ae033e93) under [GPL version 3](https://github.com/XargonWan/retroxr-mod-tardis/blob/b3b3fcd6661ade3e1da57d46c9b52f12ae033e93/LICENSE). See CREDITS.json for the changes made on 2026-12-12. No art, fonts or audio were taken from that project.
- The standalone CI utility `tools/release_notes.py` was adapted upstream from [MOG Server](https://github.com/MOG-My-Own-Games/MOG-Server/blob/HEAD/scripts/release_notes.py). Retain the [upstream notice](https://github.com/MOG-My-Own-Games/MOG-Server/blob/HEAD/NOTICE.md) and [AGPL-3.0-or-later terms](LICENSES/AGPL-3.0.txt) for the MOG portions, alongside GPLv3 for the TARDIS changes. See section 13 of both licences. This helper runs separately during releases and is absent from the installable ZIP.
- Godot, Python, NumPy, FFmpeg and the Noto Sans font used for video captions are external tools. The GitHub Actions dependencies are fetched by the workflow. None is vendored here.
