# Two changes to Gamescope for Macs

Copied unchanged from
[aurora-silicon/steamos-aurora](https://github.com/aurora-silicon/steamos-aurora),
`layer/patches/gamescope`, on 25 December 2026. `build_files/72-gamescope-build.sh`
puts them on Gamescope's own source, at the commit Aurora uses them with.

| File | What it is for |
|---|---|
| `0001-…-prefer-drm` | A Mac's graphics chip and its screen are two separate devices. This lets us say which one the screen is on. Without it Game Mode stays black. |
| `0002-…-touchpad` | Makes the pointer move at a normal speed with a trackpad. |

Their authors are named inside each file. Gamescope is under the BSD 2-Clause
licence, and so are these.

When Gamescope itself can do both, delete this folder, the Mac part of
`72-gamescope-build.sh`, and `mac_files/system/usr/libexec/aquarius-mac-gamescope`.
