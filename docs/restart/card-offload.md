# Offloading a camera card

*Card offload. Added 2026-12-18 (Royce approved). Written for somebody who has
never used Linux — you never need a terminal for any of this.*

---

## What it does, in one paragraph

You plug in the card from the **Nikon ZR**, the **RED Komodo-X**, a phone or a
drone. AquariusOS notices it is a camera card and asks **"Offload?"**. Click
**Offload** and it copies everything on the card into your **Videos** folder,
sorted by the day it was filmed, and then **reads every copy back and checks it
against the card**. When it says *"offloaded and verified"*, every single file
on your computer is a perfect copy of the one on the card, and you can format
the card with a clear conscience.

**The card is never changed.** Nothing on it is written, renamed, moved or
deleted — not even its timestamps. Offload only ever reads from it.

---

## How to use it

### 1. Plug the card in

Put the card in the reader (or plug the camera in by USB). After a second or
two a notification appears:

```
┌──────────────────────────────────────────────────────────┐
│ ⬤  Camera card detected — Offload?                     × │
│    NIKON ZR: 214 files, 86.3 GB from a Nikon card.        │
│    Offload copies it to ~/Videos/Offload, checks every    │
│    file, and never changes the card.                      │
│  [ Offload ] [ Offload + Make Editor-Ready ] [ Ignore ]   │
└──────────────────────────────────────────────────────────┘
```

**Nothing has happened yet.** It only asks. If you do nothing, or click
**Ignore**, nothing is copied.

> If the notification went away before you got to it, click the clock at the
> top of the screen — it is waiting in the list there.

### 2. Click a button

| Button | What happens |
| --- | --- |
| **Offload** | Copies and checks the card. |
| **Offload + Make Editor-Ready** | The same, and then runs **Make Editor-Ready** on the copies, so they open in DaVinci Resolve with sound (see [`ingest.md`](ingest.md)). |
| **Ignore** | Nothing. The card just stays mounted, as normal. |

### 3. Watch it work

One notification stays on screen and fills up:

```
Offloading NIKON ZR
Copying DSC_0042.NEV · 37 of 214 · 18% · about 9 min left
```

You can carry on using the computer. A big CFexpress card takes a while —
roughly the time it takes to read the card twice (once to copy, once to check).

### 4. Read the answer

When it finishes, the same notification becomes the answer:

```
NIKON ZR is offloaded and verified
Copied and verified 214 files (86.3 GB), 0 failed.
Copied to: ~/Videos/Offload/2026-12-18/NIKON ZR
Every file was read back and matches the card. You can eject it now.
[ Show in Files ]
```

If it turns **red** and says that something *could not be offloaded*, or that the
card *may be breaking*, **do not format the card** — see Troubleshooting below.

### The other two ways to start it

- **Right-click in Files.** Open the card in **Files**, right-click the empty
  space inside it, and choose **Offload Card**. (It only appears at the very top
  of a camera card.)
- **Terminal**, if you like: `aq ingest offload /run/media/$USER/NIKON_ZR`

---

## Where your files go

```
Videos/
└── Offload/
    ├── 2026-12-17/
    │   └── NIKON ZR/                ← the card's name
    │       ├── DCIM/100NZ_ZR/…      ← the camera's own folders, unchanged
    │       ├── offload-manifest.csv
    │       └── offload-checksums.xxh64
    └── 2026-12-18/
        ├── NIKON ZR/
        └── RED_A001/
            └── A001_1218AB.RDM/     ← RED reel
                └── A001_C001_1218XY.RDC/   ← one clip, always whole
                    ├── A001_C001_1218XY_001.R3D
                    └── A001_C001_1218XY_002.R3D
```

- **One folder per day filmed.** A card with two days of shooting is split into
  two day folders. The day comes from the time the camera wrote each file.
- **Inside it, the card's name**, then the camera's folders exactly as they were
  on the card, so nothing gets lost or renamed.
- **RED clips are never split.** A RED clip is a folder (`.RDC`) of several
  `.R3D` pieces that only work together. The whole folder always goes together,
  to the day the clip *started* — even if you rolled past midnight.
- **Litter is left behind:** the hidden files a Mac or Windows leaves on a card
  (`.Trashes`, `._…`, `System Volume Information`), and an `EditorReady` folder
  if one was made on the card (those copies can always be made again).

### Plugging the same card in twice

Safe. Anything already copied, and identical, is skipped — *"already
offloaded"*. So if an offload was interrupted (card pulled out, laptop went to
sleep), just run it again and it carries on.

### Two different cards with files of the same name

Nothing is ever overwritten. If `DSC_0001.NEV` is already there and it is a
*different* file, the new one is saved as `DSC_0001-2.NEV`. For RED, the clip
keeps its names and the **reel** folder gets the number instead
(`A001_1218AB-2.RDM`), because RED's software needs the clip names intact.

---

## What "verified" means

Copying a file is not the same as having a good copy. A loose cable, a tired
card reader or a full disk can produce a file that has the right name and the
right size and is quietly broken.

So for every file, Offload:

1. **Reads the card once**, writing the copy and working out a *checksum* as it
   goes — a short fingerprint (like `3f9a…e21c`) that changes completely if even
   one bit of the file is different.
2. **Writes the copy under a hidden temporary name**, and makes sure it is
   really on the disk, not just in memory.
3. **Reads the copy back from the disk** and works out its fingerprint again.
4. **Only if the two fingerprints match** does the copy get its real name. If
   they do not, it tries once more; if it still does not match, it throws the
   copy away and reports that file as failed. It never keeps a bad copy.

The fingerprints are saved beside your footage in `offload-manifest.csv` (opens
in any spreadsheet) and `offload-checksums.xxh64`. Years from now you can prove
the footage is still exactly what came off the card. (The fingerprint is
xxHash64 — the one the film industry's ASC MHL standard uses. On a machine
without it, BLAKE2b is used instead and the file is called `.b2`.)

---

## A card that is dying

Memory cards wear out, and they don't always say so. One bad spot is enough, if
it is where the card keeps its list of clips. We tried it with 300 clips, on a
card that Linux only pretends to have:

- **On a card in the older format (FAT32), 16 clips were simply gone from their
  folder.** `cp` and `rsync`, which most people copy with on Linux, both said
  that everything went well.
- **On a card in the newer format (exFAT), the folder with all the clips could
  not be opened any more.** A program that leaves out what it can't open says
  that the card is empty.

So Offload also looks after what it did *not* copy:

- What can't be read is tried a second time. If that fails too, everything else
  is still copied, and the clip or the folder is named at the end.
- When it is done, it looks into the system's own notes. Linux writes down every
  error of a card, also the ones no program is told about. If there are any, it
  says *"NIKON ZR may be breaking"*, because then nobody can know what is
  missing. (Only an account that may change the system can read these notes. The
  one you made when you set up this computer can.)

---

## Ejecting the card safely

Only after the notification says **"offloaded and verified"**:

1. In the **dock**, right-click the card's icon and choose **Eject** — or, in
   **Files**, click the ⏏ button next to the card in the sidebar.
2. Wait until the icon disappears.
3. Take the card out.

Ejecting first makes sure nothing is still being read. If Eject says the card
is *busy*, a window (Files, a video player) still has something on it open —
close it and try again.

---

## Turning the question off (and back on)

The question is **on** by default, because it never does anything without a
click. If you would rather not be asked:

```
aq ingest offload auto off      stop asking when a card is plugged in
aq ingest offload auto on       ask again
aq ingest offload auto status   which is it?
```

Right-click **Offload Card** in Files keeps working either way.

To undo an offload, just delete the folder under `Videos/Offload` — the card
was never touched, so there is nothing else to undo.

---

## Troubleshooting

**No question appeared when I plugged the card in.**
1. Did the card appear in the dock? If not, it did not mount — see
   [`hardware.md`](hardware.md).
2. `aq ingest offload auto status` — is it switched off?
3. Is it a camera card? It needs `DCIM`, a `NIKON…` folder, `PRIVATE`, or a RED
   `.RDM` folder at its very top. A card you have reorganised by hand is not
   recognised (and **Offload Card** is not offered on it either); offload it
   from a terminal with `aq ingest offload --any-folder <folder>`.
4. Drives already plugged in when you log in are never asked about. Unplug the
   card and plug it in again.

**It says that something could not be offloaded, or that the card may be breaking
(red notification).**
1. Do **not** format the card, and don't film anything on it.
2. Plug it in again, best with a different reader or cable: sometimes only that
   is broken. Then run the offload again. What is there already is skipped, and
   what was missing is added to it.
3. If it says the same again, everything that can still be read is in your
   `Videos/Offload` folder. A rescue program can often get the rest off the card,
   as long as nothing new has been written on it.
4. After that, don't use the card any more.

What could not be read, and why, is in `~/.local/state/aquarius/ingest.log`.

**It says there is not enough room.**
Nothing was copied. Free some space, or send it to an external drive:
`aq ingest offload --to /run/media/$USER/<drive> /run/media/$USER/<card>`.

**I want to see what it would do first.**
`aq ingest offload --dry-run /run/media/$USER/<card>` lists every file and
copies nothing.

---

## Bench list — check after updating

1. Plug in the Nikon ZR card. Within a few seconds: **"Camera card detected —
   Offload?"** with three buttons. Click **Ignore** — nothing appears in
   `Videos/Offload`.
2. Unplug and replug, click **Offload**. The progress notification fills up, then
   says **"offloaded and verified"**. Click **Show in Files**: day folders, the
   card's name, `DCIM/…` inside, plus `offload-manifest.csv`.
3. Offload the same card again: it finishes quickly with **"N already
   offloaded, 0 failed"**, and no `-2` files appear.
4. RED card: each `.RDC` clip folder arrives whole, with all its `.R3D` pieces,
   inside its `.RDM` reel folder, under one day.
5. Open the card in Files, right-click the empty space: **Offload Card** is at
   the top of the menu, above **Make Editor-Ready**. Inside an ordinary folder it
   is not there.
6. `aq ingest offload auto off`, replug the card: no question. `aq ingest
   offload auto on` brings it back.
