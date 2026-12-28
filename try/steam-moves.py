"""Count which files a traced program moved from where to where. Used by steam-apart.sh.

    steam-moves.py TRACE STEAM_FOLDER
"""
import collections
import re
import sys

STRING = re.compile(r'"((?:\\.|[^"\\])*)"')
LINE = re.compile(r"^\d+ +(\w+)\((.*)\) += (-?\d+)(?: (\w+))?")


def place(path, steam):
    """The first folder below steamapps, or what else it is."""
    if "/steamapps/" in path:
        rest = path.split("/steamapps/", 1)[1].split("/")
        if rest[0].startswith("appmanifest"):
            return "steamapps/*.acf"
        return "steamapps/" + ("/".join(rest[:3]) if rest[:2] == ["common", ".aquarius"] else rest[0])
    if steam and path.startswith(steam):
        return "Steam/" + path[len(steam):].strip("/").split("/")[0]
    return "elsewhere"


def main():
    trace, steam = sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else ""
    count, example = collections.Counter(), {}
    begun = {}
    for line in open(trace, errors="replace"):
        # A call that another thread interrupted is written down in two halves.
        process = line.split(" ", 1)[0]
        if line.rstrip().endswith("<unfinished ...>"):
            begun[process] = line.rstrip()[:-len("<unfinished ...>")].rstrip()
            continue
        if " resumed>" in line and process in begun:
            line = begun.pop(process) + line.split(" resumed>", 1)[1]
        found = LINE.match(line)
        if not found:
            continue
        call, inside, _, error = found.groups()
        paths = STRING.findall(inside)
        if call == "copy_file_range":
            key = ("copy_file_range", "", error or "ok")
        elif call.startswith(("rename", "link")) and len(paths) == 2:
            key = (call.rstrip("at2") if call.startswith("rename") else "link", " to ".join(place(p, steam) for p in paths), error or "ok")
        elif call.startswith("symlink") and len(paths) == 2:
            key = ("symlink", "in " + place(paths[1], steam), error or "ok")
        elif call.startswith("rmdir") and paths and "/steamapps" in paths[0]:
            key = ("rmdir", paths[0].split("/steamapps", 1)[1].count("/") * "/x" or "/", error or "ok")
        else:
            continue
        count[key] += 1
        example.setdefault(key, " -> ".join(paths))
    for (call, what, result), number in sorted(count.items()):
        if "elsewhere to elsewhere" in what:
            continue
        print(f"    {number:6} {call:8} {what:60} {result}")
        if result not in ("ok", "EEXIST", "ENOENT"):
            print("           for example", example[(call, what, result)][:300])


if __name__ == "__main__":
    main()
