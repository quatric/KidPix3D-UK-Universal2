# Kid Pix 3D UK Edition Universal 2

Port of Kid Pix 3D UK Edition 2.2.2 (build 617, `com.mackiev.kidpix3d.uk`, the `KidPix3DUKTrial.dmg` trial) to x86_64 and
arm64. It is a separate version from the English port (KidPix3D-Universal2, 2.2.4) and the Spanish Edition port
(KidPix3D-Spanish-Universal2), whose reconstruction it starts from. The editions share the engine. `docs/uk-edition.md` has the
function map from 2.2.4 and the resource comparison. The
shipped app is i386 + ppc only (Carbon/Cocoa, QuickTime, QTKit, AGL/OpenGL, ATSU), so it cannot run on current macOS.

## Layout
- `tools/` decompile and analysis helpers (shared with the HyperStudio port)
- `tools/millpack/` extractor for the Mill installer (`Archive.zp` and `Archive.zplist`)
- `tools/variant/` comparison against 2.2.4: MHK resource lists, function signature map
- `analysis/` thin i386 slices and decompiler output (not committed)
- `docs/` notes: `docs/uk-edition.md` (this edition), `docs/inventory.md`
- `src/` ported sources

## Getting the original
Download the DMG from the vendor mirror and unpack its installer with `tools/millpack` (`docs/uk-edition.md`, "Getting the
original"), copying `Setup/Libraries` into `Contents/Resources` as the installer does. The original app is not committed.

## Build
`make` builds the ported frameworks into `build/Frameworks/`.
`tools/mkbundle.sh` assembles `build/KID PIX 3D UK Edition.app`, a Universal 2 host shell that loads
the ported frameworks and the original UK Edition's resources (`STANDALONE=1` copies them in). The paths come from the
original's KPD3.cfg (`src/App/KPPaths.h`), so the UK layout (`Data`, `Libraries`, `Idea Machine` at the top of Resources, strings in `en_UK.lproj`) needs no other change.

## What runs
The drawing engine is not ported as a whole (`docs/engine-port-plan.md`), but the shell is a working
paint program: a Cocoa canvas with 78 tools whose paint code comes from the decompiled engine where it
was read (real brushes with the original's pads, blur, smear, extrusion, bristle, leaky pen, looping
lines, the colour and warp effects, gradients from the original's table, pattern tiles, the rainbow,
16 transitions, voice brushes, toons, stamps) and from the class names where it was not
(`docs/inventory.md` says which is which). The engine's base tool class, tool manager, particle system
and a QuickDraw shim are reconstructed in `src/Engine` and `src/QuickDraw` with their tests.

## Documents, objects and slide shows
Pictures save as `.kpx` documents (an MHK resource archive, as the original) or plain images, with undo
(20 deep). Text, sound and 3D toon objects stay objects beside the pixels (tTXT/tSTL, tWAV, t3DA plus
private `kPOS`/`k3DP` position records). Exports: picture with toons, red/cyan anaglyph (the shell's own
mix), H.264 movie with sound. The Slide Show (File menu) keeps pages with a time, sound and transition
each, with a thumbnail list (open, move, delete, duplicate, replace, +/- time), a player, a `.ksd` save
format, movie export and the original's XML registry form (`docs/engine-port-plan.md`, "Slide Show registry").
Not ported on purpose: the iMovie HD / DV, iTunes and Slide Show To Go exports.

## Tests
`tools/test_all.sh` runs everything (C tests on both architectures, `canvas_test` in its four modes; `BUNDLE=1` adds the click test).
`tests/canvas_test.m` (build line in the commit history; run it with and without `KP3D_RESOURCES`
pointing at the original's Resources folder), the C tests in `tests/` (`tools/test_quickdraw.sh` runs
the QuickDraw ones on both architectures) and `KP3D_CLICKTEST=1` on the built app, which presses every
button and tool.
