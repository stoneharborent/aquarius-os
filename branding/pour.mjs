// ==============================================================================
// The boot and shutdown animation — one drawing per moment in time
// ==============================================================================
// PLAIN ENGLISH
//
// This file is the ANIMATION. Not a description of it, not a copy of it — this
// is where the shapes come from.
//
// Two stories, and this file draws both:
//
//   THE POUR (starting up).  The MiracleOS mark is two peaks that stand on one
//     shared foot and make an M, and they are POURED. Two thin streams, one ice
//     and one in the accent colour, fall from above the screen onto the two
//     points; both sides of each peak then run downward from its point like
//     water in two channels, and the two inner ones meet at the shared foot;
//     and the word "MiracleOS" fades in underneath. Two and a bit seconds, and then it stops and holds still
//     until the login screen takes over.
//
//   THE WIND (shutting down).  The opposite. The word fades out first, then the
//     wind takes the mark apart from left to right, one side of a peak after
//     another, and each stroke breaks into drops that stream off to the right
//     and fade. Just under two seconds, and then the screen is dark.
//
// ------------------------------------------------------------------------------
// HOW A "FRAME" WORKS
// ------------------------------------------------------------------------------
// A moving picture is a stack of still pictures shown quickly one after
// another. Each still picture is a FRAME. Ours run at 30 frames per second, so
// the 2.2-second pour is 66 frames and the 1.9-second wind is 57.
//
// The two functions below — `bootFrame` and `shutFrame` — each take a moment in
// time, written as a number from 0 (the very start) to 1 (the very end), and
// hand back the drawing for that one moment. Ask for 66 moments spread evenly
// between 0 and 1 and you have the pour.
//
// Nothing here draws to the screen and nothing here writes a file. These are
// drawings in a text format called SVG. Turning them into the picture files the
// boot screen needs is `branding/render-plymouth-assets.sh`'s job, and that is
// the script you actually run.
//
// ------------------------------------------------------------------------------
// WHY THE WORD IS A SHAPE AND NOT TEXT
// ------------------------------------------------------------------------------
// "MiracleOS" is set in Sora. If it were left as text, whatever program draws
// these pictures would have to have Sora installed, and the day it does not the
// word silently comes out in some other typeface.
//
// So the letters are turned into an OUTLINE — a shape with no typeface attached
// — once, here, on the Mac, by the same helper the app icons use
// (`branding/icons/outline.mjs`). It reads the very Sora file the operating
// system itself ships. What ends up in the picture files is that shape, and
// nothing at boot time ever goes looking for a font.
//
// ------------------------------------------------------------------------------
// RUNNING IT BY HAND (you almost certainly do not want to)
// ------------------------------------------------------------------------------
//     node branding/pour.mjs --out <folder> [--size 288]
//
// writes one small HTML page per frame into <folder> — boot-0001.html …
// boot-0066.html, shutdown-0001.html … shutdown-0057.html, and hold.html. Each
// page holds one frame's drawing and nothing else, ready to be photographed by
// Chrome. `branding/render-plymouth-assets.sh` does that for you.
// ==============================================================================
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { outlineText } from './icons/outline.mjs';

// ------------------------------------------------------------------------------
// The colours — the ground and the word are Midnight, from branding/tokens.md;
// the two peaks are the mark's own, from branding/logo-midnight.svg
// ------------------------------------------------------------------------------
// The boot screen is a dark screen, so it uses the Midnight half of the palette,
// the same one the desktop shows in dark mode. Never pick one of these by eye:
// copy it out of tokens.md.
export const M = {
  bg: '#0B1220',        // the ground the boot screen is painted on
  ice: ['#F4FBFE', '#8FC0D6'],     // the left peak, top to bottom
  accent: ['#69D9CA', '#04897C'],  // the right peak, top to bottom: the accent
                                   // colour (#19B5A5), lighter and deeper
  ink: '#DCE9F4',       // the word "MiracleOS"
};

// ------------------------------------------------------------------------------
// The shapes, and how long each part of the animation lasts
// ------------------------------------------------------------------------------
// These are the SAME numbers as branding/logo-midnight.svg — the mark as it is
// drawn everywhere else — with one difference: each peak is written as two
// separate strokes that both START at the point on top, so that both sides can
// be drawn downward at the same time, like water running down two channels.
// Drawn as one continuous line it would have to fill from one foot, up, and
// down again.
const STROKE = 'stroke-width="17" stroke-linecap="round" stroke-linejoin="round" fill="none"';
const PEAK_A = 30.5;              // where the left peak's point is, left to right
const PEAK_B = 69.5;              // and the right peak's
const TOP = 24;                   // how far down both points are
const FOOT = 80;                  // and all the feet
const SPREAD = 19.5;              // how far a foot is to the side of its point
const LEG_LENGTH = 59.3;          // how long one side is: √(19.5² + 56²)
const SEAM = 50;                  // the shared foot. Each colour stops here.
const STREAM_TOP = -36;           // where the streams appear, near the picture's top edge.
                                  // They fade in from nothing there: the picture is
                                  // smaller than the screen, so a hard end would show.

// The mark is drawn on a grid of 100, and the frame is 64 wide. This shrinks the
// mark and sets it down where the word underneath expects it.
const PLACE = 'translate(4 7) scale(.56)';

// How many frames each animation is, and how fast they are played back. 2.2
// seconds of pour and 1.9 seconds of wind, both at 30 pictures a second.
export const FPS = 30;
export const BOOT_FRAMES = 66;    // 2.2 s
export const WIND_FRAMES = 57;    // 1.9 s

// The frame size, in pixels, at one-times. See the long note about screen sizes
// in branding/render-plymouth-assets.sh.
export const FRAME_W = 288;
export const FRAME_H = 389;

// ------------------------------------------------------------------------------
// Two bits of arithmetic used all through the drawings
// ------------------------------------------------------------------------------
// `clamp` keeps a number between 0 and 1 — it is how "this part has not started
// yet" and "this part has finished" are written without an `if` on every line.
//
// `ease` bends a straight 0-to-1 into a slow-fast-slow one. Water does not start
// and stop instantly, and neither does anything else that should look alive.
const clamp = (v) => Math.max(0, Math.min(1, v));
const ease = (t) => (t < 0 ? 0 : t > 1 ? 1 : (t < 0.5 ? 2 * t * t : 1 - Math.pow(-2 * t + 2, 2) / 2));

// ------------------------------------------------------------------------------
// The word, turned into a shape once
// ------------------------------------------------------------------------------
// Worked out the first time this file is loaded and then reused for every frame,
// because it is the same shape in all 124 of them.
//
// The numbers match what the drawing used while it was being designed: the word
// sits on a line 78 units down, centred on 32 (the middle of the 64-wide grid),
// 9.5 units tall, at Sora's Bold weight, with the letters pulled very slightly
// together (-0.2 units, written here as a fraction of the letter height because
// that is what the outline helper wants).
const WORDMARK = outlineText('MiracleOS', {
  em: 9.5,
  baseline: 78,
  cx: 32,
  wght: 700,
  tracking: -0.2 / 9.5,
});

// `word(opacity)` is the word as it appears in one frame — invisible at 0, fully
// there at 1.
const word = (opacity) =>
  `<path d="${WORDMARK.d}" fill="${M.ink}" opacity="${opacity.toFixed(2)}"/>`;

// ------------------------------------------------------------------------------
// The bits every frame shares: the gradients and the glow
// ------------------------------------------------------------------------------
// `id` has to be different in every frame. Two drawings on one page that both
// call their gradient "a" would end up sharing one gradient, and we do put many
// frames on one page while checking them.
const defs = (id) => `<defs>
    <linearGradient id="a${id}" x1="20" y1="16" x2="44" y2="88" gradientUnits="userSpaceOnUse"><stop stop-color="${M.ice[0]}"/><stop offset="1" stop-color="${M.ice[1]}"/></linearGradient>
    <linearGradient id="b${id}" x1="62" y1="16" x2="84" y2="88" gradientUnits="userSpaceOnUse"><stop stop-color="${M.accent[0]}"/><stop offset="1" stop-color="${M.accent[1]}"/></linearGradient>
    <linearGradient id="p${id}" x1="0" y1="${STREAM_TOP}" x2="0" y2="${TOP}" gradientUnits="userSpaceOnUse"><stop stop-color="${M.ice[0]}" stop-opacity="0"/><stop offset=".6" stop-color="${M.ice[0]}"/></linearGradient>
    <linearGradient id="q${id}" x1="0" y1="${STREAM_TOP}" x2="0" y2="${TOP}" gradientUnits="userSpaceOnUse"><stop stop-color="${M.accent[0]}" stop-opacity="0"/><stop offset=".6" stop-color="${M.accent[0]}"/></linearGradient>
    <clipPath id="r${id}"><path d="M${SEAM} -80H150V160H${SEAM}z"/></clipPath>
    <filter id="g${id}" x="-40%" y="-40%" width="180%" height="180%" color-interpolation-filters="sRGB"><feGaussianBlur stdDeviation="5"/></filter>
  </defs>`;

// One side of a peak, from its point down to a foot. `offset` slides the visible
// part along it: LEG_LENGTH hides it all, 0 shows it all, and going below 0 eats
// it away from the point downward.
const side = (peak, left, paint, offset) =>
  Math.abs(offset) >= LEG_LENGTH ? '' :
  `<path d="M${peak} ${TOP}L${peak + (left ? -SPREAD : SPREAD)} ${FOOT}" stroke="${paint}" ${STROKE} stroke-dasharray="${LEG_LENGTH} ${LEG_LENGTH * 2}" stroke-dashoffset="${offset.toFixed(2)}"/>`;

// The whole mark, given how far along each of its four sides is. The two inner
// sides end on the same foot, and each colour is cut off at the seam down the
// middle of it: they meet, and neither covers the other. (The ice sheet reaches
// half a unit under the accent one, so that no hairline shows between them.)
//
// While the accent side is not standing on the foot, because it has not arrived
// yet or the wind has already taken it, the ice foot is let out to its full
// round shape. Otherwise half a foot with a flat edge would be left on its own.
const mark = (id, aL, aR, bL, bR) => {
  const ice = side(PEAK_A, true, `url(#a${id})`, aL) + side(PEAK_A, false, `url(#a${id})`, aR);
  const accent = side(PEAK_B, true, `url(#b${id})`, bL) + side(PEAK_B, false, `url(#b${id})`, bR);
  const alone = clamp(Math.abs(bL) / 8.5);
  const cut = (SEAM + 0.5 + 9 * alone).toFixed(2);
  const left = `<clipPath id="l${id}"><path d="M-50 -80H${cut}V160H-50z"/></clipPath>`;
  return `${left}<g clip-path="url(#l${id})">${ice}</g><g clip-path="url(#r${id})">${accent}</g>`;
};

const open = (size) =>
  `<svg width="${size}" height="${Math.round(size * 1.35)}" viewBox="0 -16 64 102" xmlns="http://www.w3.org/2000/svg" style="overflow:visible">`;

// ==============================================================================
// THE POUR — one frame of it
// ==============================================================================
// `t` is the moment, 0 at the start and 1 at the end. What happens when:
//
//   0.00 – 0.15   the ice stream falls from above the screen onto its point
//   0.08 – 0.23   the accent one follows
//   0.15 – 0.63   both sides of the ice peak run downward from the point
//   0.23 – 0.71   and both sides of the accent one
//   0.45 – 0.73   the streams thin away, their job done
//   0.70 – 1.00   the word fades in underneath
//
// Those overlap on purpose. A sequence where each part waits politely for the
// last one to finish reads as a list of events; one where they overlap reads as
// a single movement.
export function bootFrame(size = FRAME_W, t = 1, { showWord = true } = {}) {
  const id = 'b' + Math.round(t * 1000) + '-' + size;
  const wordIn = clamp((t - 0.7) / 0.3);

  // Everything one peak does, `late` behind the other one.
  const peak = (x, colours, stream, late) => {
    const fall = clamp((t - late) / 0.15);          // how far down the stream has fallen
    const gone = clamp((t - late - 0.45) / 0.2);    // how far through thinning away it is
    const run = ease(clamp((t - late - 0.15) / 0.48));  // how far down the sides are
    const y = STREAM_TOP + (TOP - STREAM_TOP) * fall;
    // The drop runs just ahead of the stream, so the water reads as falling
    // rather than as a line growing.
    const water = fall <= 0 || gone >= 1 ? '' :
      `<path d="M${x} ${STREAM_TOP}L${x} ${y.toFixed(1)}" stroke="url(#${stream}${id})" stroke-width="${(6 * (1 - gone)).toFixed(2)}" stroke-linecap="round" fill="none" opacity="${(1 - gone).toFixed(2)}"/>`
      + (fall < 1 ? `<circle cx="${x}" cy="${(y + 9).toFixed(1)}" r="3" fill="${colours[0]}"/>` : '');
    return { run, water, offset: LEG_LENGTH * (1 - run) };
  };
  const a = peak(PEAK_A, M.ice, 'p', 0);
  const b = peak(PEAK_B, M.accent, 'q', 0.08);
  const drawn = mark(id, a.offset, a.offset, b.offset, b.offset);

  return `${open(size)}
  ${defs(id)}
  <g transform="${PLACE}">
  <g filter="url(#g${id})" opacity="${(0.22 * a.run).toFixed(2)}">${drawn}</g>
  ${a.water}${b.water}
  ${drawn}
  </g>
  ${showWord ? word(wordIn) : ''}
</svg>`;
}

// ==============================================================================
// THE WIND — one frame of it
// ==============================================================================
// The wind comes from the left. What happens when:
//
//   0.00 – 0.25   the word fades out
//   0.05 – 0.40   the first side wears away, from its foot up to the point
//   0.14 – 0.49   the next, from the point down to its foot
//   0.23 – 0.58   the third, from its foot up
//   0.32 – 0.67   and the last, from the point down
//
// and as each part of a stroke disappears, a drop is released from that exact
// spot, streams off to the right, drifts a little, and fades. The drops are what
// make it read as "blown away" rather than "erased".
export function shutFrame(size = FRAME_W, t = 0, { showWord = true } = {}) {
  const id = 's' + Math.round(t * 1000) + '-' + size;
  const wordOut = 1 - clamp(t / 0.25);

  // The four sides, in the order the wind reaches them.
  const sides = [
    { peak: PEAK_A, left: true, start: 0.05, colour: M.ice[1] },
    { peak: PEAK_A, left: false, start: 0.14, colour: M.ice[1] },
    { peak: PEAK_B, left: true, start: 0.23, colour: M.accent[1] },
    { peak: PEAK_B, left: false, start: 0.32, colour: M.accent[1] },
  ].map((s) => {
    const gone = ease(clamp((t - s.start) / 0.35));
    // A left side is worn away from its foot up, a right one from the point down.
    return { ...s, offset: (s.left ? 1 : -1) * LEG_LENGTH * gone };
  });

  // The drops: seven for each side, let go one after another along it.
  const drops = [];
  for (const s of sides) {
    for (let i = 0; i < 7; i++) {
      const k = i / 6;
      const age = clamp((t - s.start - k * 0.35) / 0.33);
      if (age <= 0 || age >= 1) continue;
      const down = s.left ? 1 - k : k;       // 0 at the point, 1 at the foot
      drops.push({
        x: s.peak + (s.left ? -1 : 1) * SPREAD * down + 62 * age,
        y: TOP + (FOOT - TOP) * down - 10 * age + (i % 2 ? 4 : -4) * age,
        r: 4 - 2 * age, a: 1 - age, colour: s.colour,
      });
    }
  }
  const drawn = mark(id, ...sides.map((s) => s.offset));

  return `${open(size)}
  ${defs(id)}
  <g transform="${PLACE}">
  <g filter="url(#g${id})" opacity="${(0.22 * (1 - clamp((t - 0.05) / 0.55))).toFixed(2)}">${drawn}</g>
  ${drawn}
  ${drops.map((p) => `<circle cx="${p.x.toFixed(1)}" cy="${p.y.toFixed(1)}" r="${p.r.toFixed(2)}" fill="${p.colour}" opacity="${p.a.toFixed(2)}"/>`).join('')}
  </g>
  ${showWord ? word(wordOut) : ''}
</svg>`;
}

// ==============================================================================
// Writing one page per frame, ready to be photographed
// ==============================================================================
// Each page holds one frame and nothing else. The background is left
// TRANSPARENT on purpose: the boot screen paints its own Midnight ground behind
// these pictures, so a background baked into them would show up as a rectangle
// around the mark.
let ground = 'transparent';
const page = (svg) => `<!doctype html><meta charset="utf-8">
<style>html,body{margin:0;padding:0;overflow:hidden;background:${ground}}</style>
${svg}
`;

// A frame's file name. FOUR DIGITS, always — boot-0001, not boot-1. The boot
// screen's own script builds these names the same way, and one that does not
// match is a picture that never appears.
export const frameName = (prefix, n) => `${prefix}-${String(n).padStart(4, '0')}`;

function main() {
  const args = process.argv.slice(2);
  const opt = (flag, fallback) => {
    const i = args.indexOf(flag);
    return i === -1 ? fallback : args[i + 1];
  };
  const out = opt('--out', null);
  const size = Number(opt('--size', FRAME_W));

  if (!out) {
    console.error('pour.mjs: --out <folder> is required. Run branding/render-plymouth-assets.sh instead.');
    process.exit(1);
  }
  if (!Number.isInteger(size) || size < 32 || size > 2048) {
    console.error(`pour.mjs: --size ${opt('--size')} is not a whole number of pixels between 32 and 2048.`);
    process.exit(1);
  }

  // --accent-map draws the same frames as MAPS instead: how much of the accent is
  // in every dot. Red is its upper shade, green its lower shade, everything else
  // is black. build_files/accent-paint.c uses them to repaint the finished pictures
  // when somebody picks another accent. Same shapes, same numbers, so a map can
  // never disagree with its picture.
  if (args.includes('--accent-map')) {
    M.ice = ['#000', '#000'];
    M.ink = '#000';
    M.accent = ['#F00', '#0F0'];
    ground = '#000';
  }
  // --accent-shades top,bottom draws the frames in two other shades. Only the
  // test uses it, to compare a repainted frame with one drawn that way.
  if (args.includes('--accent-shades')) M.accent = opt('--accent-shades').split(',');

  mkdirSync(out, { recursive: true });
  let written = 0;

  // The pour. Frame 1 is the very start (t = 0) and frame 66 is the very end
  // (t = 1), with the other 64 spread evenly between them.
  for (let n = 1; n <= BOOT_FRAMES; n++) {
    const t = (n - 1) / (BOOT_FRAMES - 1);
    writeFileSync(join(out, `${frameName('boot', n)}.html`), page(bootFrame(size, t)));
    written++;
  }

  // The wind.
  for (let n = 1; n <= WIND_FRAMES; n++) {
    const t = (n - 1) / (WIND_FRAMES - 1);
    writeFileSync(join(out, `${frameName('shutdown', n)}.html`), page(shutFrame(size, t)));
    written++;
  }

  // The hold: the finished mark, standing still. It is the pour's LAST frame,
  // asked for in exactly the same words, so the moment the pour stops there is
  // no jump. The render script proves the two pictures are byte-for-byte the
  // same after they are drawn.
  writeFileSync(join(out, 'hold.html'), page(bootFrame(size, 1)));
  written++;

  console.log(`pour.mjs: wrote ${written} frame pages at ${size}px into ${out}`);
}

// Only run the writing part when this file is started directly, so that
// importing it (to reuse `bootFrame`) does not write anything.
if (process.argv[1] && process.argv[1].endsWith('pour.mjs')) main();
