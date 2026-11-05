# Kid Pix 3D UK Edition

This port is of the UK Edition trial, `KidPix3DUKTrial.dmg` on the MacKiev mirror. It is a separate version, with its own build,
bundle and data. The English port (`KidPix3D-Universal2`, 2.2.4) and the Spanish Edition port (`KidPix3D-Spanish-Universal2`, 2.2.2)
are separate too. The code comes from the Spanish Edition port, whose paths already come from the edition's KPD3.cfg
(`src/App/KPPaths.h`). The three editions share the engine.

| | English | Spanish Edition | UK Edition |
|---|---|---|---|
| Version | 2.2.4 (build 1137) | 2.2.2 (build 856) | 2.2.2 UK (build 617) |
| Bundle id | `com.mackiev.kidpix3d` | `com.mackiev.kidpix3d.es` | `com.mackiev.kidpix3d.uk` |
| Executable | `Kid Pix 3D` (i386 + ppc) | `Kid Pix` + `serializer` | `Kid Pix` + `serializer` |
| Strings | `en.lproj` | `Spanish.lproj` | `en_UK.lproj` |
| Tool sound ids | 2.2.4's | most one above 2.2.4's | 2.2.4's |
| Paint Shapes sets | 15 | 16 | 15 |
| Costume frames | 36 (25, 5, 6) | 36 (25, 5, 6) | 23 (12, 5, 6) |

## Getting the original

The disk image holds the Mill installer `Kid Pix Installer.app`, the libraries (`Setup/Libraries`, 1.9 GB), the Acapela voices and
the user guide. In this installer, `Archive.zp` and `Archive.zplist` are in `Contents`, not `Contents/Resources`.

    hdiutil attach -readonly -nobrowse -mountpoint mnt KidPix3DUKTrial.dmg
    clang -framework Foundation -lz tools/millpack/zplist_json.m -o build/zplist_json
    build/zplist_json "mnt/Kid Pix Installer.app/Contents/Archive.zplist" > zplist.json
    python3 -I tools/millpack/zp_tree.py "mnt/Kid Pix Installer.app/Contents/Archive.zp" zplist.json orig
    ditto mnt/Setup/Libraries "orig/Kid Pix 3D UK Edition.app/Contents/Resources/Libraries"
    cp "mnt/Kid Pix User Guide.pdf" "orig/Kid Pix 3D UK Edition.app/Contents/Resources/en_UK.lproj/"

The last two steps are the installer's "Copy Libraries" and "Copy User Guide" tasks. `zp_tree.py` rebuilds the app from its file
list, with every size matching.

## Layout

The layout is the Spanish Edition's, with the English folder names:
- `Resources/KPD3.cfg` and `Resources/Data/*.MHK` (localized and shared archives together).
- `Resources/Libraries/<Backgrounds, Sounds, Stamps, Stickers, Toons, Movies, Frames>`.
- `Resources/Idea Machine`.
- `Resources/en_UK.lproj` for the strings, plists, nibs and the user guide.

The cfg's `[LoginlessDirectoryOrganization]` says so. `ApplicationResourcesPath` is the bundle's Resources, and there are no
`NonLocalized` keys. `KPPaths` resolves it with no change except taking `en_UK.lproj` as the localized folder.

## The data against 2.2.4

`tools/variant/mhkdir.c` compared each archive, resource by resource. The UK data is 2.2.4's except:
- `Buttons.MHK`: different art (`tBMH`) and hot spots (`REGS`) for a few buttons, and it lacks `tSCR` 7032 to 7036, as 2.2.2 does.
  The port does not read those scripts.
- `RPickBgColorDlg.MHK`, `Splash.MHK`: one picture each.
- `Soundfx/TransitionSounds.MHK`: the transition names (`STRL`), in UK spelling.
- `Tools/Cyclic.MHK`: the art of Paint Shapes set 25400.
- `About.MHK` is new, and `Tools/Tp_Stickers.MHK` is missing (the port reads neither).

KPD3.cfg's tool sound ids are 2.2.4's. Unlike the Spanish Edition, nothing is renumbered.

The UK libraries hold fewer costume frames: `FramesCategories.plist` lists 12 Adventure, 5 Everyday and 6 Fantasy. The click test
takes its expected counts from the plist.

## The code against 2.2.4

`tools/variant/sigmap.py` maps 2.2.4's 13,909 decompiled functions into the UK executable by masked byte signature:
- 8,511 match uniquely or at their neighbours' offset.
- 3,703 have several identical copies.
- 1,695 have no match, about the Spanish Edition's count.

The map is `docs/uk-2.2.2-function-map.tsv`:

    EN=../KidPix3D-Universal2/analysis
    lipo "orig/Kid Pix 3D UK Edition.app/Contents/MacOS/Kid Pix" -thin i386 -output KidPix-uk-i386
    python3 -I tools/variant/sigmap.py $EN/decomp/KidPix3D-i386/index.tsv $EN/KidPix3D-i386 KidPix-uk-i386 docs/uk-2.2.2-function-map.tsv

## Known

- The stamp panel has a tab for each stamp set, but only up to `RLIB_MAX_TABS` (16). The UK Edition has 20 sets, so the click test's
  check `tabCount == sets` fails. The English and Spanish ports fail it the same way.
- The trial's `serializer`, the registration and trial windows and `SMKSubmitInfo` are not ported.
