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
//   THE ARRIVAL (starting up).  The MiracleOS mark is a star in two halves, one
//     ice and one in the accent color. It comes from an Akan proverb, "God, there
//     is something in the heavens; please let it be delivered into my hands."
//     So that is what happens: a thin line of light falls from above the screen,
//     and where it lands it opens to both sides and is the star. The word
//     "MiracleOS" fades in underneath. Two and a bit seconds, and then it stops
//     and holds still until the login screen takes over.
//
//   THE RETURN (shutting down).  The opposite. The word fades out first, then the
//     star closes into a line of light and the line rises out of the picture.
//     Just under two seconds, and then the screen is dark.
//
// ------------------------------------------------------------------------------
// HOW A "FRAME" WORKS
// ------------------------------------------------------------------------------
// A moving picture is a stack of still pictures shown quickly one after
// another. Each still picture is a FRAME. Ours run at 30 frames per second, so
// the 2.2-second arrival is 66 frames and the 1.9-second return is 57.
//
// The two functions below — `bootFrame` and `shutFrame` — each take a moment in
// time, written as a number from 0 (the very start) to 1 (the very end), and
// hand back the drawing for that one moment. Ask for 66 moments spread evenly
// between 0 and 1 and you have the arrival.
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
// the two halves are the mark's own, from branding/logo-midnight.svg
// ------------------------------------------------------------------------------
// The boot screen is a dark screen, so it uses the Midnight half of the palette,
// the same one the desktop shows in dark mode. Never pick one of these by eye:
// copy it out of tokens.md.
export const M = {
  bg: '#0B1220',        // the ground the boot screen is painted on
  ice: ['#F4FBFE', '#8FC0D6'],     // the left half, top to bottom
  accent: ['#69D9CA', '#04897C'],  // the right half, top to bottom: the accent
                                   // colour (#19B5A5), lighter and deeper
  ink: '#DCE9F4',       // the word "MiracleOS"
};

// ------------------------------------------------------------------------------
// The shapes, and how long each part of the animation lasts
// ------------------------------------------------------------------------------
// These are the SAME numbers as branding/logo-midnight.svg, the mark as it is
// drawn everywhere else, on a grid of 100. Half a star is a ray up, an arm out to
// the side and a ray down, with two hollow curves between them.
const CX = 50;          // the middle, left to right
const GAP = 3.4;        // the space between the halves
const TOP = 4;          // the tip of the upper ray
const ARM = 50;         // how far down the arms sit
const TAIL = 96;        // the tip of the lower ray
const REACH = 35;       // how far an arm reaches
const HOLLOW = .2;      // how hollow the curves are
const LIGHT = 1.5;      // how wide half of the falling line is
const ABOVE = -52;      // just above the picture's top edge

// The mark is drawn on a grid of 100, and the frame is 64 wide. This shrinks the
// mark and sets it down where the word underneath expects it.
const PLACE = 'translate(4 7) scale(.56)';

// How many frames each animation is, and how fast they are played back. 2.2
// seconds of arrival and 1.9 seconds of return, both at 30 pictures a second.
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
//
// The mask lets the line of light appear out of nothing at the picture's top
// edge. The picture is smaller than the screen, so a hard end would show.
const defs = (id) => `<defs>
    <linearGradient id="a${id}" x1="30" y1="8" x2="66" y2="94" gradientUnits="userSpaceOnUse"><stop stop-color="${M.ice[0]}"/><stop offset="1" stop-color="${M.ice[1]}"/></linearGradient>
    <linearGradient id="b${id}" x1="42" y1="20" x2="60" y2="82" gradientUnits="userSpaceOnUse"><stop stop-color="${M.accent[0]}"/><stop offset="1" stop-color="${M.accent[1]}"/></linearGradient>
    <filter id="g${id}" x="-150%" y="-40%" width="400%" height="180%" color-interpolation-filters="sRGB"><feGaussianBlur stdDeviation="5"/></filter>
    <linearGradient id="e${id}" x1="0" y1="-41" x2="0" y2="-8" gradientUnits="userSpaceOnUse"><stop stop-color="#000"/><stop offset="1" stop-color="#FFF"/></linearGradient>
    <mask id="m${id}" maskUnits="userSpaceOnUse" x="-60" y="-60" width="220" height="240"><path d="M-60 -60H160V180H-60z" fill="url(#e${id})"/></mask>
  </defs>`;

// One half. `side` is -1 for the left one and 1 for the right one. The four
// lengths are what the animation moves: a line of light is only a very long and
// very narrow star, so the one becomes the other without a cut.
const half = (side, top, arm, tail, reach, paint) => {
  const x = (v) => (CX + side * (GAP / 2 + v)).toFixed(2);
  const y = (v) => v.toFixed(2);
  const a = reach * HOLLOW;
  const up = (arm - top) * HOLLOW;
  const down = (tail - arm) * HOLLOW;
  return `<path d="M${x(0)} ${y(top)}C${x(a)} ${y(arm - 2 * up)} ${x(2 * a)} ${y(arm - up)} ${x(reach)} ${y(arm)}`
    + `C${x(2 * a)} ${y(arm + down)} ${x(a)} ${y(arm + 2 * down)} ${x(0)} ${y(tail)}Z" fill="${paint}"/>`;
};

const star = (id, top, tail, reach) => {
  if (tail - top < 1) return '';
  const arm = Math.min(ARM, (top + tail) / 2);
  return half(-1, top, arm, tail, reach, `url(#a${id})`) + half(1, top, arm, tail, reach, `url(#b${id})`);
};

const mix = (from, to, k) => from + (to - from) * k;

const open = (size) =>
  `<svg width="${size}" height="${Math.round(size * 1.35)}" viewBox="0 -16 64 102" xmlns="http://www.w3.org/2000/svg" style="overflow:visible">`;

const picture = (size, id, glow, drawn, wordNow) => `${open(size)}
  ${defs(id)}
  <g transform="${PLACE}" mask="url(#m${id})">
  <g filter="url(#g${id})" opacity="${glow.toFixed(2)}">${drawn}</g>
  ${drawn}
  </g>
  ${wordNow}
</svg>`;

// ------------------------------------------------------------------------------
// The arrival: one moment of starting up
// ------------------------------------------------------------------------------
// The line falls in the first third, faster and faster. When its tip reaches the
// lower end of the star the upper end is still catching up, and the arms open.
export function bootFrame(size = FRAME_W, t = 1, { showWord = true } = {}) {
  const id = 'b' + Math.round(t * 1000) + '-' + size;
  const fall = Math.pow(clamp((t - 0.02) / 0.3), 1.8);
  const catching = ease(clamp((t - 0.18) / 0.34));
  const opening = 1 - Math.pow(1 - clamp((t - 0.3) / 0.42), 3);
  const drawn = star(id, mix(ABOVE, TOP, catching), mix(ABOVE, TAIL, fall), mix(LIGHT, REACH, opening));
  const glow = mix(0.55, 0.22, opening);
  return picture(size, id, glow, drawn, showWord ? word(clamp((t - 0.7) / 0.3)) : '');
}

// ------------------------------------------------------------------------------
// The return: one moment of shutting down
// ------------------------------------------------------------------------------
export function shutFrame(size = FRAME_W, t = 0, { showWord = true } = {}) {
  const id = 's' + Math.round(t * 1000) + '-' + size;
  const closing = ease(clamp((t - 0.12) / 0.4));
  const rising = Math.pow(clamp((t - 0.46) / 0.5), 1.8);
  const following = Math.pow(clamp((t - 0.42) / 0.36), 1.8);
  const drawn = star(id, mix(TOP, ABOVE, following), mix(TAIL, ABOVE, rising), mix(REACH, LIGHT, closing));
  const glow = mix(0.22, 0.55, closing);
  return picture(size, id, glow, drawn, showWord ? word(1 - clamp(t / 0.25)) : '');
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
