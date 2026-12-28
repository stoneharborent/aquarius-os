"""Which files did a new version bring, and where do they belong?

    whats-new.py NEW WHERE

NEW: the new files in ostree's store, with their sizes. WHERE: what `ostree ls` says
about the finished system (SYSTEM) and about each layer it is made of (LAYER).
"""
import collections
import sys

GB = 1e9
size = {}
for row in open(sys.argv[1], encoding="utf-8"):
    name, number = row.rstrip("\n").split("\t")
    if name.endswith(".file"):
        size[name.replace("/", "")[:-5]] = int(number)
place = {"SYSTEM": {}, "LAYER": {}}
times = collections.Counter()
for row in open(sys.argv[2], encoding="utf-8", errors="replace"):
    parts = row.rstrip("\n").split(None, 6)
    if len(parts) == 7 and parts[1].startswith("-") and parts[5] in size:
        place[parts[0]].setdefault(parts[5], parts[6])
        times[parts[0]] += 1

system = {c: p for c, p in place["SYSTEM"].items()}
hidden = {c: p for c, p in place["LAYER"].items() if c not in system}
lost = [c for c in size if c not in system and c not in hidden]
print(f"NEW    {len(size)} files, {sum(size.values()) / GB:.2f} GB: "
      f"{sum(size[c] for c in system) / GB:.2f} in the system, "
      f"{sum(size[c] for c in hidden) / GB:.2f} only in a layer below, "
      f"{sum(size[c] for c in lost) / GB:.2f} unknown")
for title, files in (("in the system", system), ("only in a layer below", hidden)):
    groups = collections.Counter()
    for checksum, path in files.items():
        groups["/".join(path.split("/")[:5])] += size[checksum]
    print(f"       {title}, by folder:")
    for folder, total in groups.most_common(14):
        print(f"       {total / 1e6:8.0f} MB  {folder}")
    print(f"       {title}, the biggest files:")
    for checksum in sorted(files, key=lambda c: -size[c])[:14]:
        print(f"       {size[checksum] / 1e6:8.0f} MB  {files[checksum]}")
