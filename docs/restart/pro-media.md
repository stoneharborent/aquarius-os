# Pro camera files — ProRes, DNxHR, H.265, RED R3D — and `aq codecs` / `aq red`

*Written 2026-12-18 (Fedora 45 feature branch `feat/f45-pro-media-colour`).
Assumes you have never used Linux.*

---

## The one-paragraph version

AquariusOS can open and make the professional video formats your cameras and
DaVinci Resolve use — ProRes, DNxHR, H.265, H.264, AV1 — and it can use the
graphics card's own video engines to do it (NVIDIA's **NVENC** on the RTX 5080;
**VA-API** on AMD and Intel, including the Ally). That was mostly true before;
what is new is that **every build now proves it** and fails if any of it is
missing, and that one command, **`aq codecs`**, tells you in plain English what
*your* machine can do. There is also something new for the RED Komodo-X:
**pictures of `.R3D` clips in Files**, once you have downloaded RED's free
REDline tool (`aq red setup` walks you through it).

---

## Which camera file opens where

| Your file | Files / Quick Look (Space) | DaVinci Resolve | `ffmpeg` / Make Editor-Ready |
| --- | --- | --- | --- |
| Nikon ZR **H.265 .MOV** | ✅ picture and plays | ✅ Studio on NVIDIA; free Resolve: run **Make Editor-Ready** first ([ingest.md](ingest.md)) | ✅ |
| Nikon ZR **ProRes 422 HQ** | ✅ picture and plays | ✅ | ✅ |
| Nikon ZR **ProRes RAW** | depends on ffmpeg version (`aq codecs` says) | ✅ | ffmpeg 8 and newer |
| Nikon ZR **N-RAW (.NEV)** | ❌ generic icon | ✅ recent Resolve | ❌ |
| RED Komodo-X **R3D** (and the ZR's **R3D NE**) | ✅ **picture only**, once REDline is installed or a proxy sits beside it — Space **cannot play** it | ✅ | ❌ |
| DNxHR, AV1, H.264 | ✅ | ✅ (H.264: Studio) | ✅ |

**The honest line about RED:** Space in Files (Quick Look) shows the clip's
picture and its details. It will **never play** an R3D — nothing on Linux
except RED's own software and Resolve can decode RED's format, and RED's
licence does not let AquariusOS ship RED's decoder. Play and edit R3D in
Resolve.

---

## `aq codecs` — what can this computer do?

1. Open a terminal: press the key with the Aquarius mark on it, type
   "Terminal", press Return.
2. Type `aq codecs` and press Return.
3. Wait 5 to 30 seconds. It prints three lists, every line a **yes** or a
   **no**:
   - **OPEN** — formats this computer can read.
   - **MAKE** — formats it can write using the processor.
   - **GRAPHICS CARD** — it really asks NVENC and VA-API to encode one second
     of a test picture (thrown away; nothing is saved). A **yes** means that
     engine works on this machine right now.

`aq codecs --quick` skips the graphics-card part. It changes nothing and never
asks for a password.

What to expect:

- **Desktop with the RTX 5080 (NVIDIA image):** NVENC H.264, H.265 **and AV1**
  say yes. VA-API lines on the NVIDIA card say no — that is normal; on NVIDIA,
  VA-API only *plays* video, and NVENC is what encodes.
- **The Ally (AMD):** NVENC says no (there is no NVIDIA card — expected), and
  VA-API H.264 / H.265 / AV1 on AMD say yes.
- **An Intel machine:** VA-API on Intel says yes, using Intel's own video
  driver, which AquariusOS now includes (it is called `intel-media-driver`).

---

## RED clips in Files

### Turning it on (once, about five minutes)

AquariusOS is not allowed to include RED's tool, so you download it yourself.
It is free.

1. Open a terminal and type `aq red setup`. It prints these same steps.
2. In the web browser, go to **https://www.red.com/downloads** (sign in with a
   free RED account if it asks).
3. Find **REDline for Linux** — on its own, or inside the **R3D SDK** download —
   and download the newest one. Accept RED's licence.
4. In Files, open **Downloads** and double-click the file to unpack it.
5. Back in the terminal, copy the unpacked folder into your home folder:

   ```
   mkdir -p ~/.local/share/red
   cp -r ~/Downloads/<the unpacked folder> ~/.local/share/red/
   chmod +x ~/.local/share/red/*/REDline
   ```

   (Type the first few letters of the folder's name and press Tab to fill in
   the rest.) If REDline came as one single file, `~/.local/bin/` is fine too.
6. Run `aq red setup` again. It should say **Found it**, and it makes Files
   forget every earlier "no picture" answer for RED clips.
7. Make the pictures for your clips once — the card's folder, or your footage
   folder:

   ```
   aq red thumbs ~/Videos
   ```

   Open the folder in Files: every clip now has a picture.

**Why step 7 exists.** GNOME runs every thumbnail program inside a sealed box
that can see the operating system's own folder (`/usr`) and the one clip —
not your home folder, so not REDline, and not the files beside the clip. So
`aq red thumbs` makes the pictures outside the box, as you, and files them
exactly where Files looks first. Run it again on a new card.

### Without REDline: proxies

If a clip has a small **.mov or .mp4 copy** with the same name — beside it, in
a `Proxy` folder next to the card's folders, or the copy **Make Editor-Ready**
put in `EditorReady` — the picture is taken from that instead. RED's clip
names end in a segment number (`…_001.R3D`); a proxy without it still counts.

The order is always: **REDline first, then a proxy, then the normal video
icon.**

### Turning it off / undoing it

- Delete REDline: `rm -r ~/.local/share/red` (and `~/.local/bin/REDline` if you
  put it there). Nothing else changes.
- Remove the pictures: delete `~/.cache/thumbnails` — Files rebuilds what it
  needs.
- If a REDline release changes its options, put your own, one per line, in
  `~/.config/aquarius/redline-args` (lines starting with `#` are ignored).

---

## Bench list — check after updating

1. `aq codecs` on the RTX 5080 desktop → every NVENC line says **yes**.
2. `aq codecs` on the Ally → VA-API H.264 and H.265 on AMD say **yes**.
3. Open a ZR ProRes clip in Files and press **Space** → it plays.
4. `aq red status` → after setup it says **REDline: installed**.
5. `aq red thumbs` on a Komodo-X card folder → "made N, could not 0"; Files
   shows pictures, and Space shows the picture (not a player).

---

## Troubleshooting

| What you see | What it means / what to do |
| --- | --- |
| `aq codecs`: every NVENC line **no** on the NVIDIA desktop | The NVIDIA driver is not running. Run `nvidia-smi`; see [nvidia-notes.md](nvidia-notes.md). |
| VA-API **no** on AMD/Intel | Run `vainfo`. If it says no driver, the graphics driver did not load — paste `vainfo` into a bench log. |
| R3D clips still show the plain icon | Run `aq red status`. No REDline and no proxy → nothing can draw it. With REDline: run `aq red thumbs FOLDER`. |
| `aq red thumbs` says "could not" with REDline installed | Run REDline on one clip by hand to see its message: `~/.local/share/red/*/REDline --i CLIP.R3D --outDir /tmp/t --o t --format 1`. If it complains about an option, put working ones in `~/.config/aquarius/redline-args`. |
| Space on an R3D shows an error | It should show a picture and details. Report it with `aq red status`. |

---

## How the build proves it (for whoever maintains this)

- `build_files/20-hardware-media.sh` installs `intel-media-driver` and checks
  `iHD_drv_video.so` is on disk (wherever the package puts it).
- `build_files/87-pro-media-colour.sh` asks the finished ffmpeg for decoders
  prores, dnxhd, hevc, h264, AV1 (libdav1d or native) and encoders prores_ks,
  dnxhd, hevc/h264/av1_nvenc, hevc/h264_vaapi; asks GStreamer for
  `avdec_prores`; runs `aq codecs` with no graphics card (it must still finish);
  registers `video/x-red-r3d` and reads it back for `clip.R3D`; checks the
  thumbnail entry; refuses an image that contains REDline; and runs
  `tests/test-r3d-thumbnailer.py` against the installed picture maker.
- Files: `/usr/libexec/aquarius-codecs`, `/usr/libexec/aquarius-red`,
  `/usr/libexec/aquarius-r3d-thumbnailer`,
  `/usr/share/thumbnailers/aquarius-r3d.thumbnailer`,
  `/usr/share/mime/packages/aquarius-r3d.xml`.
- Not checked by the build (needs real hardware or RED's tool): whether NVENC
  / VA-API *work* (that is `aq codecs`), and REDline's exact options.
