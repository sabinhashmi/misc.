/* Canvas-painted textures: laterite pavers, wall blocks, painted shack
   boards, chalk menus, the brass plinth plate. Painted at high resolution
   and mip-mapped with anisotropy so they stay crisp at grazing angles. */
import * as THREE from 'three';
import { rng } from './common.js';

let ANISO = 8;
export const setAniso = (a) => { ANISO = a; };

function canvas(w, h) { const c = document.createElement('canvas'); c.width = w; c.height = h; return c; }
function tex(c, { repeat = false, srgb = true } = {}) {
  const t = new THREE.CanvasTexture(c);
  if (srgb) t.colorSpace = THREE.SRGBColorSpace;
  t.anisotropy = ANISO;
  t.generateMipmaps = true;
  t.minFilter = THREE.LinearMipmapLinearFilter;
  if (repeat) t.wrapS = t.wrapT = THREE.RepeatWrapping;
  return t;
}
function rr(g, x, y, w, h, r) {
  g.beginPath(); g.moveTo(x + r, y); g.arcTo(x + w, y, x + w, y + h, r); g.arcTo(x + w, y + h, x, y + h, r);
  g.arcTo(x, y + h, x, y, r); g.arcTo(x, y, x + w, y, r); g.closePath();
}
function grain(g, w, h, amt, seed = 3) {
  const img = g.getImageData(0, 0, w, h), d = img.data, r = rng(seed);
  for (let i = 0; i < d.length; i += 4) { const n = (r() - 0.5) * amt; d[i] += n; d[i + 1] += n; d[i + 2] += n; }
  g.putImageData(img, 0, 0);
}
function pores(g, x, y, w, h, n, r, dark = 'rgba(45,16,8,', light = 'rgba(235,180,130,') {
  for (let k = 0; k < n; k++) {
    const px = x + r() * w, py = y + r() * h, s = 0.6 + r() * r() * 3.2;
    g.fillStyle = (r() < 0.72 ? dark : light) + (0.18 + r() * 0.4) + ')';
    g.beginPath(); g.ellipse(px, py, s, s * (0.6 + r() * 0.5), r() * 3, 0, 7); g.fill();
  }
}

/* Laterite paving for the cliff path — colour + bump, tiles seamlessly. */
export function paverTextures(size = 1024) {
  const c = canvas(size, size), g = c.getContext('2d');
  const b = canvas(size, size), gb = b.getContext('2d');
  g.fillStyle = '#5A3020'; g.fillRect(0, 0, size, size);
  gb.fillStyle = '#000'; gb.fillRect(0, 0, size, size);
  const r = rng(11), rows = 5, rh = size / rows;
  const hues = ['#A04B2C', '#B05A35', '#8F4126', '#BC6A42', '#9C5133', '#A85A3C'];
  for (let row = 0; row < rows; row++) {
    let x = -r() * rh;
    while (x < size) {
      const w = rh * (0.85 + r() * 0.95);
      const hue = hues[Math.floor(r() * hues.length)];
      const shift = (r() - 0.5) * 4;
      for (const ox of [0, -size, size]) {
        const bx = x + ox + 4, by = row * rh + 4 + shift, bw = w - 8, bh = rh - 8;
        if (bx > size || bx + bw < 0) continue;
        g.fillStyle = hue; rr(g, bx, by, bw, bh, 9); g.fill();
        const gr = g.createLinearGradient(bx, by, bx, by + bh);
        gr.addColorStop(0, 'rgba(255,220,180,0.10)'); gr.addColorStop(0.5, 'rgba(0,0,0,0)'); gr.addColorStop(1, 'rgba(40,15,5,0.18)');
        g.fillStyle = gr; rr(g, bx, by, bw, bh, 9); g.fill();
        g.save(); rr(g, bx, by, bw, bh, 9); g.clip();
        pores(g, bx, by, bw, bh, (bw * bh) / 120, rng((row * 977 + Math.floor(x)) | 0));
        g.restore();
        gb.fillStyle = '#9a9a9a'; rr(gb, bx, by, bw, bh, 9); gb.fill();
        gb.save(); rr(gb, bx, by, bw, bh, 9); gb.clip();
        pores(gb, bx, by, bw, bh, (bw * bh) / 160, rng((row * 977 + Math.floor(x)) | 0), 'rgba(20,20,20,', 'rgba(200,200,200,');
        gb.restore();
      }
      x += w;
    }
  }
  grain(g, size, size, 14, 5);
  return { map: tex(c, { repeat: true }), bump: tex(b, { repeat: true, srgb: false }) };
}

/* Porous laterite block for walls and plinths. */
export function lateriteBlock(size = 512) {
  const c = canvas(size, size), g = c.getContext('2d'), r = rng(23);
  g.fillStyle = '#A24E2E'; g.fillRect(0, 0, size, size);
  for (let i = 0; i < 40; i++) {
    g.fillStyle = `rgba(${150 + r() * 50},${60 + r() * 30},${35 + r() * 20},0.25)`;
    g.beginPath(); g.ellipse(r() * size, r() * size, 20 + r() * 80, 10 + r() * 40, r() * 3, 0, 7); g.fill();
  }
  pores(g, 0, 0, size, size, 2600, r);
  g.strokeStyle = 'rgba(60,25,12,0.55)'; g.lineWidth = 6; g.strokeRect(0, 0, size, size);
  grain(g, size, size, 16, 9);
  return tex(c);
}

/* Hand-painted shack sign. */
export function boardTexture({ no, name, place, year, paint = '#2F6F6C', inkOn = '#F3EAD6' }) {
  const W = 1024, H = 280, c = canvas(W, H), g = c.getContext('2d'), r = rng(no.charCodeAt(1) * 31);
  g.fillStyle = '#3A2A1E'; g.fillRect(0, 0, W, H);
  g.fillStyle = paint; rr(g, 10, 10, W - 20, H - 20, 14); g.fill();
  // brush streaks
  for (let i = 0; i < 160; i++) {
    g.strokeStyle = `rgba(${r() < 0.5 ? '255,255,255' : '0,0,0'},${0.025 + r() * 0.04})`;
    g.lineWidth = 2 + r() * 6; const y = 14 + r() * (H - 28);
    g.beginPath(); g.moveTo(14 + r() * 40, y); g.lineTo(W - 14 - r() * 40, y + (r() - 0.5) * 6); g.stroke();
  }
  g.strokeStyle = inkOn; g.globalAlpha = 0.55; g.lineWidth = 3; rr(g, 30, 30, W - 60, H - 60, 10); g.stroke(); g.globalAlpha = 1;
  g.fillStyle = inkOn; g.textBaseline = 'alphabetic';
  g.font = '500 30px "IBM Plex Mono"'; g.textAlign = 'left';
  g.fillText(`${no}  ·  ${year}`, 64, 92);
  g.textAlign = 'right'; g.fillText(place.toUpperCase(), W - 64, 92);
  g.textAlign = 'center';
  g.font = '600 112px "Inter Tight"';
  g.fillText(name, W / 2, 214);
  // wear
  g.globalCompositeOperation = 'destination-out';
  for (let i = 0; i < 260; i++) { g.fillStyle = `rgba(0,0,0,${0.08 + r() * 0.25})`; g.beginPath(); g.arc(r() * W, r() * H, 0.5 + r() * 2.5, 0, 7); g.fill(); }
  g.globalCompositeOperation = 'destination-over'; g.fillStyle = '#3A2A1E'; g.fillRect(0, 0, W, H);
  g.globalCompositeOperation = 'source-over';
  grain(g, W, H, 12, no.charCodeAt(1));
  return tex(c);
}

/* Chalk A-frame menu with three short lines. */
export function chalkTexture(lines, seed = 1) {
  const W = 512, H = 720, c = canvas(W, H), g = c.getContext('2d'), r = rng(seed * 13);
  g.fillStyle = '#5B3B26'; g.fillRect(0, 0, W, H);
  g.fillStyle = '#26302B'; g.fillRect(26, 26, W - 52, H - 52);
  for (let i = 0; i < 40; i++) { // smudges
    g.fillStyle = `rgba(230,230,220,${0.015 + r() * 0.03})`;
    g.beginPath(); g.ellipse(40 + r() * (W - 80), 40 + r() * (H - 80), 30 + r() * 90, 12 + r() * 30, r() * 3, 0, 7); g.fill();
  }
  g.fillStyle = 'rgba(244,240,228,0.92)'; g.textAlign = 'center';
  g.font = '500 30px "IBM Plex Mono"'; g.fillText(lines[0], W / 2, 120);
  g.strokeStyle = 'rgba(244,240,228,0.5)'; g.lineWidth = 2;
  g.beginPath(); g.moveTo(140, 150); g.lineTo(W - 140, 150); g.stroke();
  g.font = 'italic 300 52px "IBM Plex Serif"';
  wrap(g, lines[1], W / 2, 250, W - 110, 62);
  g.font = '500 26px "IBM Plex Mono"'; g.fillStyle = 'rgba(232,190,120,0.95)';
  wrap(g, lines[2], W / 2, 520, W - 110, 38);
  g.font = '500 22px "IBM Plex Mono"'; g.fillStyle = 'rgba(244,240,228,0.6)';
  g.fillText('— walk on —', W / 2, H - 70);
  grain(g, W, H, 18, seed);
  return tex(c);
}
function wrap(g, text, x, y, maxW, lh) {
  const words = text.split(' '); let line = ''; let yy = y;
  for (const w of words) {
    const t = line ? line + ' ' + w : w;
    if (g.measureText(t).width > maxW && line) { g.fillText(line, x, yy); line = w; yy += lh; } else line = t;
  }
  g.fillText(line, x, yy);
}

/* Engraved brass plate for the diorama plinth. */
export function plateTexture(text, sub) {
  const W = 1024, H = 128, c = canvas(W, H), g = c.getContext('2d');
  const gr = g.createLinearGradient(0, 0, 0, H);
  gr.addColorStop(0, '#C9A86A'); gr.addColorStop(0.5, '#A8874E'); gr.addColorStop(1, '#8C6E3B');
  g.fillStyle = gr; g.fillRect(0, 0, W, H);
  g.strokeStyle = 'rgba(60,40,15,0.6)'; g.lineWidth = 3; g.strokeRect(10, 10, W - 20, H - 20);
  g.fillStyle = 'rgba(48,32,12,0.92)'; g.textAlign = 'center';
  g.font = '600 40px "Inter Tight"'; g.fillText(text, W / 2, 62);
  g.font = '500 22px "IBM Plex Mono"'; g.fillText(sub, W / 2, 98);
  grain(g, W, H, 10, 2);
  return tex(c);
}

/* Soft radial blob, used for the plinth contact shadow. */
export function blobTexture() {
  const S = 256, c = canvas(S, S), g = c.getContext('2d');
  const gr = g.createRadialGradient(S / 2, S / 2, 0, S / 2, S / 2, S / 2);
  gr.addColorStop(0, 'rgba(0,0,0,1)'); gr.addColorStop(0.55, 'rgba(0,0,0,0.55)'); gr.addColorStop(1, 'rgba(0,0,0,0)');
  g.fillStyle = gr; g.fillRect(0, 0, S, S);
  return tex(c, { srgb: false });
}
