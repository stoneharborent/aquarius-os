#!/usr/bin/bash
# ==============================================================================
# Step 79 (builder stage only) — compiling the accent color's painter
# ==============================================================================
# Runs in a throwaway Fedora container, like 74-xremap-build.sh, so that no
# compiler reaches the finished system. One C file of ours, and libpng, which the
# finished system already has because its boot screen needs it.
# What the program does: the note at the top of accent-paint.c.
# ==============================================================================

# shellcheck source=build_files/aq-lib.sh
source "$(dirname "$0")/aq-lib.sh"

say "Installing the compiler"
aq_dnf install gcc libpng-devel

say "accent-paint"
install -d /out
gcc -O2 -Wall -Wextra -Werror -Wno-error=format-truncation -Wno-error=stringop-truncation \
    -o /out/accent-paint "$(dirname "$0")/accent-paint.c" -lpng -lm

# The two shades it works out for the standard teal, on a dark background.
# branding/logo-midnight.svg is drawn in exactly these.
if [ "$(/out/accent-paint --shades 19B5A5 | tr '\n' ' ')" = "#69D9CA #04897C " ]; then
    ok "it works, and the standard teal gives the shades the mark is drawn in"
else
    bad "it gives other shades for the standard teal than the mark is drawn in"
fi
aq_finish "The accent color's painter"
