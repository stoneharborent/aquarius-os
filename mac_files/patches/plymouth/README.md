# One change to the startup picture's program

Plymouth is the program that draws the star at startup. When the login screen takes
over, it could draw one more frame out of memory that it had already given back, and
crash. On December 28, 2026 that happened twice in a row in the rehearsal on GitHub,
where everything runs slowly. On a Mac it would be rare, and the login screen comes
either way.

| File | What it is for |
|---|---|
| `0001-…-freed-splash.patch` | Stops the timer for the next frame when the picture goes away. |
| `test-freed-splash.c` | Shows the crash each time without the change, and none with it. |

`build_files/21-mac-plymouth-build.sh` builds Aurora's Plymouth again with this
change, and `21-mac-plymouth.sh` puts it in the image.

The same fault was found earlier by the author of
[Jitsusama/core.nix](https://github.com/Jitsusama/core.nix/pull/745), who solves it
the same way. Plymouth is under the GPL, version 2 or later, and so is this change.

When the change no longer fits, Plymouth has probably solved it. Then delete this
folder, the two scripts and their lines in `Containerfile.mac`.
