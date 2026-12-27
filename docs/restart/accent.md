# The accent color

MiracleOS has one accent color. The standard one is teal, `#19B5A5`, and people
can choose their own in Settings. It shows everywhere: in the desktop, on the
login screen, in the shutdown animation, and in the mark at startup.

```
aq accent              the color in use
aq accent '#F4743B'    use another one
aq accent reset        back to teal
```

Settings runs the same command. Nobody at the screen is asked for a password;
over SSH use `sudo aq accent ...`.

## Where the color is kept

| Place | Who reads it | Who writes it |
|---|---|---|
| `accent` in `~/.config/miracleos/desktop.json` | the desktop | Settings |
| `/etc/miracleos/accent` | login screen, About page, shutdown | `aq accent` |
| `miracle_accent` in `/boot/grub2/grubenv` | startup | `aq accent` |

Three places, because at startup nobody is logged in and the disk may still be
locked. There is one accent for the computer's own screens, even with several
accounts: the last one chosen.

## How it reaches the first picture

1. The image ships the kernel option `$miracle_accent`
   (`/usr/lib/bootc/kargs.d/06-miracleos-accent.toml`).
2. GRUB, the start menu, replaces words that start with `$` with what is in its
   own notes: `miracleos.accent=F4743B`, or nothing at all. Fedora CoreOS uses
   the same trick for its first start.
3. In the boot ramdisk, just before the boot screen starts,
   `miracleos-accent-theme` repaints the frames into `/run/plymouth/themes`.
   Plymouth looks there before it looks in the system's own folder.
4. Later in the start, `miracleos-accent.service` does the same for the shutdown
   frames, and lays repainted copies over the login and About logos.

Nothing in the system itself is changed, and if any step fails the computer
starts in teal.

**Why not `rpm-ostree kargs`?** It makes a new version of the system for every
change, and that pushes out the previous version you could go back to. Picking a
color must not cost anyone their way back.

**`$miracle_accent` must never be the first kernel option.** When it is empty and
first, GRUB throws the rest of the line away. That is why the file's name starts
with `06`: it comes after `05-aquarius-boot.toml`.

## How a finished picture changes color

Next to every picture there is a map (`/usr/share/miracleos/accent`): red is how
much of the accent's upper shade is in a dot, green the lower shade, blue the
plain accent. `accent-paint` (source: `build_files/accent-paint.c`) moves each dot
by exactly that much. The two shades are worked out from the one accent, for dark
and for light backgrounds. Very dark and very pale colors are brought towards the
middle, so the mark can always be seen.

## After changing the mark

```
bash branding/render-plymouth-assets.sh
bash branding/render-about-logo.sh
bash branding/render-logo-png.sh
bash branding/render-accent-maps.sh     <- last
./tests/test-accent.sh
```

`tests/test-accent.sh` notices a map that belongs to an older drawing.
`tests/rehearse-mac-convert.sh` checks the whole road in a virtual computer that
really starts, with GRUB, the ramdisk and Plymouth.
