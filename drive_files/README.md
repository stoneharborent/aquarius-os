# Miracle Drive's part in the background

What keeps the folder "Miracle Drive" in step with somebody's own Drive.

**Don't change anything in `system/` by hand.** It is made from another repository,
`aquarius-drive`, which is private because the Drive's server and its iPhone app are in it:

```
linux/packaging/system.sh  …/aquarius-os/drive_files/system
```

The first lines of `aquarius-sync.mjs` say from which commit it was made. The folders in
`system/` are those of the finished system:

| File | What it does |
|---|---|
| `usr/lib/aquarius-drive/aquarius-sync.mjs` | The program, all of it in one file |
| `usr/bin/aquarius-sync` | Starts it with what is special in MiracleOS, and is its command for a terminal |
| `usr/lib/systemd/user/aquarius-sync.service` | How it runs in the background |
| `usr/lib/systemd/user/aquarius-sync-login.service` | Starts that with the desktop, for whoever has signed in |
| `usr/share/icons/…/miracle-drive.png` | The picture on its notifications |
| `usr/share/licenses/aquarius-drive/LICENSES.txt` | The license of the one package in it that isn't ours |

`build_files/83-miracle-drive.sh` puts it into the image, and `tests/test-miracle-drive.sh`
tries it there. What people see of Miracle Drive is in Files and in Settings, in the
repository `aquarius-shell`. Guide: `docs/restart/drive.md`.

The license is the one of this repository, Apache-2.0.
