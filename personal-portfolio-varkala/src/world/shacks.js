/* Cliff-top cafés in the Varkala manner: laterite plinth, plank deck,
   painted walls, thatch or terracotta roof, a hand-painted sign, a chalk
   A-frame by the path, fairy lights for the evening. One per chapter. */
import * as THREE from 'three';
import { Kit, col, rng } from './common.js';
import { boardTexture, chalkTexture, lateriteBlock } from './textures.js';

const WOOD = [col('#8A5A36'), col('#7B4E2E'), col('#94623F'), col('#6E4426')];
const DARK = col('#4A3020');

function jitter(c, r, a = 0.12) { return c.clone().multiplyScalar(1 - a / 2 + r() * a); }

export function buildShack(opt, seed) {
  const r = rng(seed);
  const k = new Kit();
  const W = opt.w || 4.8, D = opt.d || 3.8;
  const paintC = col(opt.paint);
  const lat = col('#9C4B2D');
  const F = 0.56; // deck height

  // plinth & step
  k.box(W + 0.5, 0.9, D + 0.5, lat, 0, F - 0.5, 0);
  k.box(1.5, 0.28, 0.55, jitter(lat, r), 0, 0.14, D / 2 + 0.5);
  // deck planks
  const nP = 14;
  for (let i = 0; i < nP; i++) k.box(W, 0.06, D / nP - 0.014, jitter(WOOD[i % 4], r), 0, F, -D / 2 + (i + 0.5) * (D / nP));
  // back wall: vertical planks, weathered paint
  const nB = 18;
  for (let i = 0; i < nB; i++) {
    const c = paintC.clone().lerp(WOOD[i % 4], r() * 0.18).multiplyScalar(0.9 + r() * 0.15);
    k.box(W / nB - 0.012, 2.5, 0.07, c, -W / 2 + (i + 0.5) * (W / nB), F + 1.25, -D / 2 + 0.05);
  }
  // side half-walls
  for (const sx of [-1, 1]) for (let j = 0; j < 4; j++) {
    k.box(0.07, 0.24, D - 0.1, paintC.clone().lerp(WOOD[j], r() * 0.2).multiplyScalar(0.92 + r() * 0.12), sx * (W / 2 - 0.04), F + 0.16 + j * 0.27, 0);
  }
  // posts
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) k.box(0.14, 2.6, 0.14, DARK, sx * (W / 2 - 0.07), F + 1.3, sz * (D / 2 - 0.08));
  // front railing with an entrance gap
  const railY = F + 0.9;
  for (const sx of [-1, 1]) {
    const x0 = sx * 0.75, x1 = sx * (W / 2 - 0.1), len = Math.abs(x1 - x0);
    k.box(len, 0.07, 0.08, jitter(WOOD[1], r), (x0 + x1) / 2, railY, D / 2 - 0.08);
    k.box(len, 0.05, 0.05, jitter(WOOD[1], r), (x0 + x1) / 2, F + 0.35, D / 2 - 0.08);
    for (let x = Math.min(x0, x1); x < Math.max(x0, x1); x += 0.17) k.box(0.035, 0.85, 0.035, jitter(WOOD[3], r), x, F + 0.45, D / 2 - 0.08);
  }
  // roof
  const R = F + 3.55, E = F + 2.5;
  const zf = D / 2 + 0.9, zb = -D / 2 - 0.55;
  const thatch = [col('#B08E5A'), col('#9C7B4A'), col('#C4A26C'), col('#8A6A40')];
  const tile = [col('#B4532E'), col('#A3482A'), col('#C0613A'), col('#93402A')];
  const pal = opt.roof === 'tile' ? tile : thatch;
  for (const [z1, sign] of [[zf, 1], [zb, -1]]) {
    const run = Math.abs(z1), rise = R - E, slope = Math.atan2(rise, run), lenS = Math.hypot(run, rise);
    const rows = opt.roof === 'tile' ? 10 : 8;
    for (let i = 0; i < rows; i++) {
      const t = (i + 0.5) / rows;
      const zc = sign * run * t, yc = R - rise * t;
      const rowL = (lenS / rows) * 1.35;
      const lift = (rows - i) * 0.012;
      k.box(W + 0.9, opt.roof === 'tile' ? 0.07 : 0.13, rowL, jitter(pal[i % 4], r, 0.18), 0, yc + lift + 0.02, zc, -sign * slope, 0, 0);
      if (opt.roof === 'tile') {
        for (let x = -W / 2 - 0.4; x < W / 2 + 0.45; x += 0.24) {
          k.add(new THREE.CylinderGeometry(0.07, 0.07, rowL * 0.95, 6, 1, false, 0, Math.PI), jitter(pal[(i + Math.floor(x * 4)) & 3], r, 0.2), x, yc + lift + 0.06, zc, Math.PI / 2 - sign * slope, 0, 0);
        }
      }
    }
    if (opt.roof !== 'tile' && sign === 1) {
      // hanging thatch fringe at the front eave
      for (let x = -W / 2 - 0.45; x < W / 2 + 0.45; x += 0.06) {
        const l = 0.18 + r() * 0.26;
        k.box(0.05, l, 0.02, jitter(thatch[3], r, 0.25), x, E - l / 2 + 0.04, zf + 0.02);
      }
    }
  }
  k.box(W + 1.0, 0.16, 0.36, pal[3], 0, R + 0.06, 0);
  // gable ends: woven mat triangles
  for (const sx of [-1, 1]) {
    const g = new THREE.BufferGeometry();
    const x = sx * (W / 2 - 0.02), y0 = F + 2.5;
    const v = [x, y0, -D / 2, x, y0, D / 2, x, R - 0.05, 0];
    if (sx < 0) [v[3], v[4], v[5], v[0], v[1], v[2]] = [v[0], v[1], v[2], v[3], v[4], v[5]];
    g.setAttribute('position', new THREE.Float32BufferAttribute(v, 3));
    g.computeVertexNormals();
    k.add(g, col('#A68B5D'));
    const g2 = g.clone(); const p = g2.attributes.position.array;
    [p[0], p[1], p[2], p[3], p[4], p[5]] = [p[3], p[4], p[5], p[0], p[1], p[2]];
    g2.computeVertexNormals(); k.add(g2, col('#7E6845'));
  }
  // counter, shelf and bottles
  k.box(W * 0.6, 1.0, 0.6, jitter(WOOD[3], r), 0, F + 0.5, -D / 2 + 0.55);
  k.box(W * 0.64, 0.06, 0.7, WOOD[2], 0, F + 1.02, -D / 2 + 0.55);
  k.box(W * 0.7, 0.04, 0.22, WOOD[0], 0, F + 1.75, -D / 2 + 0.2);
  const bottle = [col('#2E6B4A'), col('#8A3B2A'), col('#D9B45A'), col('#E8E2D2'), col('#3B5E8A')];
  for (let i = 0; i < 12; i++) k.box(0.08, 0.2 + r() * 0.12, 0.08, bottle[i % 5], -W * 0.32 + i * (W * 0.64 / 11), F + 1.88, -D / 2 + 0.2);
  // tables & stools
  for (const tx of [-1.25, 1.25]) {
    const tz = D / 2 - 0.95;
    k.cyl(0.4, 0.4, 0.05, 16, WOOD[0], tx, F + 0.76, tz);
    k.cyl(0.04, 0.05, 0.74, 6, DARK, tx, F + 0.38, tz);
    for (const a of [0.6, 2.4, 4.0]) k.cyl(0.16, 0.14, 0.46, 10, jitter(WOOD[2], r), tx + Math.cos(a) * 0.62, F + 0.23, tz + Math.sin(a) * 0.62);
  }
  // potted plants on the plinth corners
  for (const sx of [-1, 1]) {
    k.cyl(0.22, 0.17, 0.4, 10, col('#A0522D'), sx * (W / 2 + 0.05), F + 0.2, D / 2 + 0.08);
    k.add(new THREE.IcosahedronGeometry(0.32, 1), col('#4A6B26'), sx * (W / 2 + 0.05), F + 0.62, D / 2 + 0.08);
  }
  // lantern
  k.box(0.2, 0.28, 0.2, col('#3A2A1A'), 0, E - 0.75, D / 2 + 0.3);

  const geo = k.build();
  const group = new THREE.Group();
  const body = new THREE.Mesh(geo, new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.86 }));
  body.castShadow = true; body.receiveShadow = true;
  group.add(body);

  // plinth laterite texture overlay (front face)
  const latFace = new THREE.Mesh(new THREE.PlaneGeometry(W + 0.5, 0.9), new THREE.MeshStandardMaterial({ map: lateriteBlock(), roughness: 0.95 }));
  latFace.position.set(0, F - 0.5, D / 2 + 0.252);
  group.add(latFace);

  // sign board hanging under the front eave
  const board = new THREE.Mesh(new THREE.PlaneGeometry(2.6, 0.71), new THREE.MeshStandardMaterial({ map: boardTexture(opt.board), roughness: 0.75 }));
  board.position.set(0, E - 0.28, D / 2 + 0.62);
  board.rotation.x = -0.06;
  board.castShadow = true;
  group.add(board);

  // chalk A-frame at the path edge
  const chalk = new THREE.Group();
  const cm = new THREE.MeshStandardMaterial({ map: chalkTexture(opt.chalk, seed), roughness: 0.9 });
  const back = new THREE.MeshStandardMaterial({ color: col('#4E3422'), roughness: 0.9 });
  const front = new THREE.Mesh(new THREE.PlaneGeometry(0.62, 0.88), cm);
  front.position.set(0, 0.45, 0.13); front.rotation.x = -0.28;
  const rear = new THREE.Mesh(new THREE.BoxGeometry(0.62, 0.88, 0.02), back);
  rear.position.set(0, 0.45, -0.13); rear.rotation.x = 0.28;
  const frontBack = new THREE.Mesh(new THREE.BoxGeometry(0.62, 0.88, 0.02), back);
  frontBack.position.set(0, 0.45, 0.12); frontBack.rotation.x = -0.28;
  chalk.add(frontBack, front, rear);
  chalk.traverse((o) => { o.castShadow = true; });
  chalk.position.set(-W / 2 + 0.4, 0, D / 2 + 1.05);
  chalk.rotation.y = 0.35;
  group.add(chalk);

  // fairy light positions (local), a sagging string under the front eave
  const bulbs = [];
  const n = 26;
  for (let i = 0; i < n; i++) {
    const t = i / (n - 1), x = -W / 2 - 0.4 + t * (W + 0.8);
    const seg = (t * 3) % 1;
    bulbs.push(new THREE.Vector3(x, E - 0.08 - Math.sin(seg * Math.PI) * 0.22, zf - 0.08));
  }
  bulbs.push(new THREE.Vector3(0, E - 0.78, D / 2 + 0.3)); // lantern
  return { group, bulbs, W, D, F, E };
}
