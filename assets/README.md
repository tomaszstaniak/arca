# Arca icons

`runtime/icon/` holds the Workbench icons of the program (`arca`), its ReadMe
(`text`) and its drawer (`drawer`), each normal and selected.
`packaging/make-icons.py` puts them into the `.info` files; packaging needs no
image-processing dependency.

The program and text icons are original artwork, 64x64, drawn to sit next to
Gorilla. `source/icon/icon.lua` draws them, and the mark on the drawer, with
Aseprite:

    aseprite -b --script-param name=arca --script-param outdir=assets/runtime/icon --script assets/source/icon/icon.lua
    aseprite -b --script-param name=text --script-param outdir=assets/runtime/icon --script assets/source/icon/icon.lua

The drawer icon is GPL, unlike the rest: `source/icon/gorilla/def_Drawer.png` is the
unchanged drawer of [Gorilla](https://github.com/aros-development-team/AROS/tree/master/images/IconSets/Gorilla),
the default icon set of AROS, distributed under the GNU General Public License
(`source/icon/gorilla/LEGAL`, `../licenses/Gorilla-drawer-GPL-2.0.txt`).
`scripts/make-drawer-icon.py` puts the mark on it (needs Pillow):

    scripts/make-drawer-icon.py assets/source/icon/gorilla/def_Drawer.png assets/source/icon/drawer-mark.png assets/runtime/icon/drawer

The program icon follows the orca archive-box artwork supplied by the author,
kept in `source/orca/original.png`; the website shows that artwork. Its cleaned
master is `source/orca/application.png`, and `python3
scripts/render-application-icon.py` with Pillow reproduces the master and the
exports in `runtime/orca/`.

## Packing preview

The start window loads system DefIcons through icon.library, independently of
Arca.info. It tries the selected format's conventional names (LHA, ZIP, 7z/7zip,
TGZ/GZIP), then Archive, then the system project default. Missing format artwork
therefore does not require bundled interface icons. A system with one Archive
icon may show the same image for several formats; the extension below it still
changes. Custom file-identification hooks can use different names.

The preview uses the original icon pixel dimensions, overriding desktop scaling
only for these in-memory images. Small DefIcons are never enlarged. The icon and
instructions share one drop target; there is no separate arrow. System settings
and files are unchanged;
no companion .info is created for a packed archive. Preview images are reloaded whenever the window is reopened.
