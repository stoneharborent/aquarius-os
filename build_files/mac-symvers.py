#!/usr/bin/env python3
"""Write Module.symvers for a kernel that was shipped without one.

A module can only be compiled against a list of what the kernel offers to
modules. `make` writes that list (Module.symvers) while it builds the kernel,
and a finished kernel package does not carry it. But the finished kernel holds
the same facts, because it needs them to load modules. This reads them back
out: from the kernel itself, and from each module that offers something.

    mac-symvers.py /usr/lib/modules/<version> > Module.symvers

The checksum column is 0 everywhere, which is right only for a kernel built
without CONFIG_MODVERSIONS. The caller checks that.
"""
import struct
import sys
from pathlib import Path

# One entry of the kernel's list, `struct kernel_symbol`: three 32-bit
# distances (to the symbol, to its name, to its namespace), each counted from
# its own place. Beside it is one byte of flags; bit 0 means "GPL modules only".
ENTRY = 12
GPL = 1


def text(data, at):
    return data[at:data.index(b'\0', at)].decode()


def row(name, owner, gpl, namespace):
    kind = 'EXPORT_SYMBOL_GPL' if gpl else 'EXPORT_SYMBOL'
    return f'0x00000000\t{name}\t{owner}\t{kind}\t{namespace}'


def kernel(folder):
    marks = {}
    for line in (folder / 'System.map').read_text().splitlines():
        address, _, name = line.split()[:3]
        marks[name] = int(address, 16)
    image = (folder / 'vmlinuz').read_bytes()
    if image[56:60] != b'ARM\x64':
        sys.exit(f'{folder}/vmlinuz is not a plain ARM kernel image')
    base = marks['_text']
    start, stop = (marks[f'__{end}___ksymtab'] - base for end in ('start', 'stop'))
    flags = marks['__start___kflagstab'] - base
    if (stop - start) % ENTRY or marks['__stop___kflagstab'] - base - flags != (stop - start) // ENTRY:
        sys.exit('the list inside the kernel does not have the layout this script knows')
    for number, at in enumerate(range(start, stop, ENTRY)):
        to_name, to_space = struct.unpack_from('<ii', image, at + 4)
        name = text(image, at + 4 + to_name)
        if marks.get(f'__ksymtab_{name}') != at + base:
            sys.exit(f'the kernel and its System.map disagree about {name}')
        yield row(name, 'vmlinux', image[flags + number] & GPL, text(image, at + 8 + to_space))


def module(path, owner):
    data = path.read_bytes()
    offset, = struct.unpack_from('<Q', data, 40)
    size, count, names = struct.unpack_from('<HHH', data, 58)
    sections = [struct.unpack_from('<IIQQQQIIQQ', data, offset + size * i) for i in range(count)]
    called = {text(data, sections[names][4] + s[0]): i for i, s in enumerate(sections)}
    if '__ksymtab' not in called:
        return
    table = called['__ksymtab']
    flags = sections[called['__kflagstab']][4]
    symtab = sections[called['.symtab']]
    strings = sections[symtab[6]][4]

    def symbol(index):
        name, _, _, section, value, _ = struct.unpack_from('<IBBHQQ', data, symtab[4] + 24 * index)
        return text(data, strings + name), section, value

    # Which piece of text each entry points at is written as a relocation.
    points_at = {}
    relocations = sections[called['.rela__ksymtab']]
    for at in range(relocations[4], relocations[4] + relocations[5], 24):
        place, info, extra = struct.unpack_from('<QQq', data, at)
        _, section, value = symbol(info >> 32)
        if place % ENTRY:
            points_at[place] = text(data, sections[section][4] + value + extra)
    for number in range(sections[table][5] // ENTRY):
        yield row(points_at[number * ENTRY + 4], owner, data[flags + number] & GPL,
                  points_at[number * ENTRY + 8])


def main():
    folder = Path(sys.argv[1])
    rows = list(kernel(folder))
    for path in sorted(folder.rglob('*.ko')):
        rows += module(path, str(path.relative_to(folder).with_suffix('')).removeprefix('kernel/'))
    print('\n'.join(rows))


if __name__ == '__main__':
    main()
