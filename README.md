# Scion on a Mac-like Linux (research, never merged)

This branch only tests [Scion](https://github.com/inigo99/scion), which runs Mac
apps on Linux without macOS. It builds nothing for the operating system.

1. **control**: Scion and real Mac apps on GitHub's ARM computer (4 KB memory pages).
2. **mac-kernel**: the same on the kernel from our published Mac image (16 KB memory
   pages, as on a real Mac), inside a virtual computer.

Results and pictures land on the branch `scion-test-results`.
