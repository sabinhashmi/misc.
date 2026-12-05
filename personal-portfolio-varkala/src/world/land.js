/* The land: a red laterite cliff with a beach below and the Arabian Sea on
   the left (−x). The cliff-top path runs along −z towards the lighthouse.
   Everything is analytic so the sea shader can share the coastline. */
import * as THREE from 'three';
import { fbm, vnoise, smooth, clamp01, col, patch, rng, U, Kit, GLSL_NOISE } from './common.js';
import { paverTextures, lateriteBlock, plateTexture, blobTexture } from './textures.js';

export const BOX = { x0: -46, x1: 30, z0: -178, z1: 26 };
export const TOP = 13, BASE = -9, CF = 2.4;

const bumpZ = (z, c, w) => { const t = (z - c) / w; return Math.exp(-t * t); };
export const edgeX = (z) => -8 + 2.2 * Math.sin(z * 0.045 + 1.0) + 1.3 * Math.sin(z * 0.11 + 0.5) - 7 * bumpZ(z, -140, 16);
export const beachW = (z) => Math.max(1.4, 8.0 - 5.5 * bumpZ(z, -140, 16) + 1.6 * Math.sin(z * 0.07 + 2.0));
export const shoreX = (z) => edgeX(z) - CF - beachW(z);
export const pathX = (z) => edgeX(z) + 4.4 + 0.5 * Math.sin(z * 0.09);
const gully = (z) => (fbm(z * 0.32, 3.7, 3) - 0.5) * 1.1;

export const GLSL_LAND = /* glsl */`
float bumpZ(float z, float c, float w){ float t=(z-c)/w; return exp(-t*t); }
float edgeX(float z){ return -8.0 + 2.2*sin(z*0.045+1.0) + 1.3*sin(z*0.11+0.5) - 7.0*bumpZ(z,-140.0,16.0); }
float beachW(float z){ return max(1.4, 8.0 - 5.5*bumpZ(z,-140.0,16.0) + 1.6*sin(z*0.07+2.0)); }
float shoreX(float z){ return edgeX(z) - ${CF.toFixed(2)} - beachW(z); }
`;

function topH(x, z) {
  const e = edgeX(z);
  let y = TOP + 0.45 * Math.sin(x * 0.07 + z * 0.025) + 0.3 * Math.sin(z * 0.12 - x * 0.04) + (fbm(x * 0.06, z * 0.06, 3) - 0.5) * 0.7;
  y += Math.max(0, x - e - 14) * 0.05;
  const hx = smooth(36, 120, x);
  if (hx > 0) y += hx * (fbm(x * 0.012, z * 0.012, 4) * 36 - 6);
  return y;
}

export function height(x, z) {
  const ee = edgeX(z) + gully(z);
  if (x >= ee) {
    const lip = 1 - smooth(0, 1.5, x - ee);
    return topH(x, z) - lip * lip * 1.1;
  }
  const xb = ee - CF;
  if (x > xb) {
    const t = (ee - x) / CF;
    const top = topH(ee, z) - 1.1;
    let y = top + (1.7 - top) * Math.pow(t, 0.62);
    const s = Math.sin(Math.PI * t);
    y += Math.sin(t * 10.0 + z * 0.21) * 0.22 * s + (fbm(z * 0.9, t * 3, 2) - 0.5) * 0.6 * s;
    return y;
  }
  const xs = shoreX(z);
  if (x >= xs) {
    const d = clamp01((x - xs) / Math.max(0.3, xb - xs));
    return 1.7 * Math.pow(d, 1.6) + (fbm(x * 0.6, z * 0.6, 2) - 0.5) * 0.08 * d;
  }
  return Math.max(-8, -(xs - x) * 0.22);
}

/* --- colouring --------------------------------------------------------- */
const C = {
  grassA: col('#8C8A48'), grassB: col('#5C7233'), straw: col('#B49B5F'), soil: col('#9A4E2E'), soilDark: col('#6B3420'),
  red1: col('#8A321C'), red2: col('#A8482A'), ochre: col('#C27B45'), pale: col('#DCC3A0'), clay: col('#B9AE9C'), dark: col('#4C2416'),
  moss: col('#55632D'), sand: col('#DDC195'), sandWet: col('#A88C68'), sea1: col('#8C7A5C'), sea2: col('#3C4A45'),
};
const _c = new THREE.Color();
function colorAt(x, y, z, ny, out) {
  const ee = edgeX(z) + gully(z);
  if (x >= ee - 0.05 && ny > 0.5) {
    const n = fbm(x * 0.11, z * 0.11, 3), n2 = fbm(x * 0.37 + 7, z * 0.37, 2);
    out.copy(C.grassA).lerp(C.grassB, smooth(0.35, 0.68, n));
    out.lerp(C.straw, smooth(0.55, 0.78, n2) * 0.7);
    const dp = Math.abs(x - pathX(z));
    out.lerp(C.soil, (1 - smooth(1.3, 2.8, dp)) * 0.8);
    out.lerp(C.soil, (1 - smooth(0.1, 1.7, x - ee)) * 0.9);
    out.multiplyScalar(0.94 + vnoise(x * 1.7, z * 1.7) * 0.12);
    return out;
  }
  if (y > 1.0 && x > ee - CF - 0.5) {
    const w = (fbm(z * 0.06, y * 0.4, 3) - 0.5) * 1.6;
    const yy = y + w;
    const band = 0.5 + 0.5 * Math.sin(yy * 4.2 + fbm(z * 0.2, yy, 2) * 3);
    if (yy > 8.5) out.copy(C.red2).lerp(C.red1, band * 0.7);
    else if (yy > 5.0) out.copy(C.red2).lerp(C.ochre, smooth(8.5, 5.0, yy)).lerp(C.red1, band * 0.25);
    else out.copy(C.ochre).lerp(C.pale, smooth(5.0, 2.8, yy)).lerp(C.clay, band * 0.35);
    out.lerp(C.dark, smooth(0.86, 1.0, band) * 0.35);
    out.lerp(C.soilDark, smooth(TOP - 3, TOP - 0.8, y) * 0.35);
    if (ny > 0.45) out.lerp(C.moss, clamp01((ny - 0.45) * 1.6) * fbm(x + z, y, 2));
    out.multiplyScalar(0.9 + vnoise(x * 3.1, z * 3.1 + y * 2) * 0.18);
    return out;
  }
  if (y > -0.05) {
    const wet = 1 - smooth(0.0, 0.45, y);
    return out.copy(C.sand).lerp(C.sandWet, wet).multiplyScalar(0.95 + vnoise(x * 2, z * 2) * 0.1);
  }
  return out.copy(C.sea1).lerp(C.sea2, smooth(0, 6, -y));
}

function colorize(g) {
  const p = g.attributes.position, n = g.attributes.normal, a = new Float32Array(p.count * 3);
  for (let i = 0; i < p.count; i++) {
    colorAt(p.getX(i), p.getY(i), p.getZ(i), n.getY(i), _c);
    a[i * 3] = _c.r; a[i * 3 + 1] = _c.g; a[i * 3 + 2] = _c.b;
  }
  g.setAttribute('color', new THREE.BufferAttribute(a, 3));
}

function gridIndex(nx, nz) {
  const idx = new Uint32Array((nx - 1) * (nz - 1) * 6);
  let k = 0;
  for (let j = 0; j < nz - 1; j++) for (let i = 0; i < nx - 1; i++) {
    const a = j * nx + i, b = a + 1, c = a + nx, d = c + 1;
    idx[k++] = a; idx[k++] = b; idx[k++] = c; idx[k++] = b; idx[k++] = d; idx[k++] = c;
  }
  return idx;
}

/* Core terrain: rows follow the cliff line, so the face is dense. */
function coreTerrain(tier) {
  const offs = [];
  let v = -46;
  while (v < -12) { offs.push(v); v += 1.5; }
  while (v < -4.6) { offs.push(v); v += 0.6; }
  while (v < 2.2) { offs.push(v); v += tier.mobile ? 0.3 : 0.2; }
  while (v < 10) { offs.push(v); v += 0.45; }
  while (v < 52) { offs.push(v); v += 1.1; }
  const nx = offs.length + 2;
  const dz = tier.mobile ? 0.7 : 0.45;
  const nz = Math.ceil((BOX.z1 - BOX.z0) / dz) + 1;
  const pos = new Float32Array(nx * nz * 3);
  for (let j = 0; j < nz; j++) {
    const z = BOX.z1 - (j * (BOX.z1 - BOX.z0)) / (nz - 1);
    const e = edgeX(z);
    for (let i = 0; i < nx; i++) {
      const x = i === 0 ? BOX.x0 : i === nx - 1 ? BOX.x1 : Math.min(BOX.x1, Math.max(BOX.x0, e + offs[i - 1]));
      const k = (j * nx + i) * 3;
      pos[k] = x; pos[k + 1] = height(x, z); pos[k + 2] = z;
    }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  g.setIndex(new THREE.BufferAttribute(gridIndex(nx, nz), 1));
  g.computeVertexNormals();
  colorize(g);
  return g;
}

/* Outer world: the same coast continuing to the horizon, revealed when
   the diorama opens up. Coarse, and hidden inside the core. */
function outerTerrain(tier) {
  const S = tier.mobile ? 6 : 3.5;
  const X0 = -420, X1 = 640, Z0 = -820, Z1 = 300;
  const nx = Math.ceil((X1 - X0) / S) + 1, nz = Math.ceil((Z1 - Z0) / S) + 1;
  const pos = new Float32Array(nx * nz * 3);
  for (let j = 0; j < nz; j++) {
    const z = Z1 - j * S;
    for (let i = 0; i < nx; i++) {
      const x = X0 + i * S, k = (j * nx + i) * 3;
      pos[k] = x; pos[k + 1] = height(x, z) - 0.12; pos[k + 2] = z;
    }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  g.setIndex(new THREE.BufferAttribute(gridIndex(nx, nz), 1));
  g.computeVertexNormals();
  colorize(g);
  return g;
}

/* The cut sides of the diorama slab: strata coloured in the shader. */
function skirts() {
  const land = [], top = [], nrm = [], water = [], wcol = [];
  const sides = [
    { a: [BOX.x0, BOX.z1], b: [BOX.x0, BOX.z0], n: [-1, 0, 0] },
    { a: [BOX.x1, BOX.z0], b: [BOX.x1, BOX.z1], n: [1, 0, 0] },
    { a: [BOX.x1, BOX.z1], b: [BOX.x0, BOX.z1], n: [0, 0, 1] },
    { a: [BOX.x0, BOX.z0], b: [BOX.x1, BOX.z0], n: [0, 0, -1] },
  ];
  const wTop = col('#3F8E8C'), wBot = col('#0C2E42');
  for (const s of sides) {
    const len = Math.hypot(s.b[0] - s.a[0], s.b[1] - s.a[1]);
    const N = Math.ceil(len / 0.3);
    for (let k = 0; k < N; k++) {
      const t0 = k / N, t1 = (k + 1) / N;
      const x0 = s.a[0] + (s.b[0] - s.a[0]) * t0, z0 = s.a[1] + (s.b[1] - s.a[1]) * t0;
      const x1 = s.a[0] + (s.b[0] - s.a[0]) * t1, z1 = s.a[1] + (s.b[1] - s.a[1]) * t1;
      const h0 = height(x0, z0), h1 = height(x1, z1);
      // land quad (h -> BASE). Winding chosen so the face points outwards.
      const q = [[x0, h0, z0], [x1, BASE, z1], [x0, BASE, z0], [x0, h0, z0], [x1, h1, z1], [x1, BASE, z1]];
      const tops = [h0, h1, h0, h0, h1, h1];
      q.forEach((p, i) => { land.push(...p); top.push(tops[i]); nrm.push(...s.n); });
      if (h0 < 0 || h1 < 0) {
        const a0 = Math.min(h0, 0), a1 = Math.min(h1, 0);
        const w = [[x0, -0.02, z0], [x1, a1, z1], [x0, a0, z0], [x0, -0.02, z0], [x1, -0.02, z1], [x1, a1, z1]];
        w.forEach((p) => {
          water.push(...p);
          const c = wTop.clone().lerp(wBot, clamp01(-p[1] / 7));
          wcol.push(c.r, c.g, c.b);
        });
      }
    }
  }
  const lg = new THREE.BufferGeometry();
  lg.setAttribute('position', new THREE.Float32BufferAttribute(land, 3));
  lg.setAttribute('normal', new THREE.Float32BufferAttribute(nrm, 3));
  lg.setAttribute('aTop', new THREE.Float32BufferAttribute(top, 1));
  const wg = new THREE.BufferGeometry();
  wg.setAttribute('position', new THREE.Float32BufferAttribute(water, 3));
  wg.setAttribute('color', new THREE.Float32BufferAttribute(wcol, 3));

  const lm = new THREE.MeshStandardMaterial({ roughness: 1 });
  lm.customProgramCacheKey = () => 'skirt';
  lm.onBeforeCompile = (s) => {
    s.vertexShader = 'attribute float aTop;\nvarying float vTop;\nvarying vec3 vSP;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvTop = aTop; vSP = position;');
    s.fragmentShader = 'varying float vTop;\nvarying vec3 vSP;\n' + GLSL_NOISE + s.fragmentShader.replace('#include <color_fragment>', `#include <color_fragment>
      {
        float d = vTop - vSP.y;
        float u = vSP.x + vSP.z;
        float m = fbm(vec2(u*0.5, vSP.y*1.3));
        float ln = fbm(vec2(u*0.05, vSP.y*5.0));
        vec3 c;
        if (vTop > 1.0) {
          vec3 soil = vec3(0.16,0.07,0.035), red = vec3(0.42,0.11,0.05), red2 = vec3(0.30,0.075,0.035);
          vec3 och = vec3(0.56,0.25,0.10), pale = vec3(0.72,0.58,0.42), clay = vec3(0.42,0.40,0.38), deep = vec3(0.12,0.10,0.10);
          c = mix(red, red2, smoothstep(0.4,0.7,m));
          c = mix(c, och, smoothstep(5.0, 9.0, d + (m-0.5)*3.0));
          c = mix(c, pale, smoothstep(9.0, 13.0, d + (ln-0.5)*4.0));
          c = mix(c, clay, smoothstep(15.0, 19.0, d + (m-0.5)*2.0));
          c = mix(c, deep, smoothstep(20.0, 23.0, d));
          c = mix(soil, c, smoothstep(0.15, 0.6, d));
        } else {
          vec3 sand = vec3(0.70,0.54,0.33), grey = vec3(0.30,0.28,0.24), deep = vec3(0.12,0.10,0.10);
          c = mix(sand, grey, smoothstep(0.5, 4.0, d + (ln-0.5)*2.0));
          c = mix(c, deep, smoothstep(8.0, 14.0, d));
        }
        c *= 0.85 + 0.3*ln;
        c *= 0.92 + 0.16*smoothstep(0.45,0.55,fract(vSP.y*1.7 + m*1.5));
        diffuseColor.rgb = c;
      }`);
  };
  const landMesh = new THREE.Mesh(lg, lm);
  landMesh.receiveShadow = true; landMesh.castShadow = true;
  const waterMesh = new THREE.Mesh(wg, new THREE.MeshBasicMaterial({ vertexColors: true }));
  return { landMesh, waterMesh };
}

/* Path ribbon with laterite pavers and pale curbs. */
function pathMeshes(tier) {
  const { map, bump } = paverTextures(tier.mobile ? 512 : 1024);
  const W = 2.8, z0 = 24, z1 = -127, step = 0.4;
  const pos = [], uv = [], idx = [];
  const curb = new Kit();
  const curbC = col('#CBBFA8');
  let s = 0, prevX = pathX(z0), prevZ = z0, rows = 0;
  const across = 6;
  for (let z = z0; z >= z1; z -= step) {
    const x = pathX(z);
    s += Math.hypot(x - prevX, z - prevZ); prevX = x; prevZ = z;
    const tx = pathX(z - 0.2) - pathX(z + 0.2), tz = -0.4;
    const tl = Math.hypot(tx, tz), nxp = -tz / tl, nzp = tx / tl; // side normal
    for (let a = 0; a <= across; a++) {
      const u = a / across, o = (u - 0.5) * W;
      const px = x + nxp * o, pz = z + nzp * o;
      pos.push(px, height(px, pz) + 0.05, pz);
      uv.push(u, s / W);
    }
    rows++;
  }
  for (let r = 0; r < rows - 1; r++) for (let a = 0; a < across; a++) {
    const i = r * (across + 1) + a, j = i + across + 1;
    idx.push(i, j, i + 1, i + 1, j, j + 1);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  g.setIndex(idx);
  g.computeVertexNormals();
  // fix winding if normals point down
  if (g.attributes.normal.getY(0) < 0) { const ix = g.index.array; for (let i = 0; i < ix.length; i += 3) { const t = ix[i + 1]; ix[i + 1] = ix[i + 2]; ix[i + 2] = t; } g.computeVertexNormals(); }
  const mat = new THREE.MeshStandardMaterial({ map, bumpMap: bump, bumpScale: 2.2, roughness: 0.92, color: 0xffffff });
  const mesh = new THREE.Mesh(g, mat);
  mesh.receiveShadow = true;

  // curbs: short blocks along both edges
  for (let z = z0; z >= z1; z -= 0.9) {
    const x = pathX(z);
    const ang = Math.atan2(pathX(z - 0.3) - pathX(z + 0.3), -0.6);
    for (const side of [-1, 1]) {
      const px = x + side * (W / 2 + 0.06), pz = z;
      curb.box(0.16, 0.16, 0.86, curbC.clone().multiplyScalar(0.9 + Math.random() * 0.15), px, height(px, pz) + 0.07, pz, 0, ang, 0);
    }
  }
  const curbMesh = new THREE.Mesh(curb.build(), new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.95 }));
  curbMesh.receiveShadow = true; curbMesh.castShadow = true;
  return { mesh, curbMesh };
}

/* Low laterite parapet along the cliff edge. */
function wall() {
  const map = lateriteBlock();
  const geo = new THREE.BoxGeometry(1.1, 0.55, 0.38);
  const list = [];
  const r = rng(5);
  for (let z = 22; z > -150; z -= 1.14) {
    if (r() < 0.07) continue;
    const x = edgeX(z) + 1.75 + gully(z) * 0.4;
    const ang = Math.atan2(edgeX(z - 0.3) - edgeX(z + 0.3), -0.6);
    list.push([x, height(x, z) + 0.2, z, ang + (r() - 0.5) * 0.04, 0.9 + r() * 0.2]);
  }
  const mesh = new THREE.InstancedMesh(geo, new THREE.MeshStandardMaterial({ map, roughness: 0.95, color: 0xf2e2d8 }), list.length);
  const m = new THREE.Matrix4(), q = new THREE.Quaternion(), e = new THREE.Euler(), p = new THREE.Vector3(), sc = new THREE.Vector3();
  list.forEach((w, i) => { e.set(0, w[3] + Math.PI / 2, 0); q.setFromEuler(e); p.set(w[0], w[1], w[2]); sc.set(1, w[4], 1); m.compose(p, q, sc); mesh.setMatrixAt(i, m); });
  mesh.castShadow = true; mesh.receiveShadow = true;
  return mesh;
}

/* Fallen laterite boulders and dark rocks along the beach. */
function rocks() {
  const geo = new THREE.IcosahedronGeometry(1, 2);
  const p = geo.attributes.position;
  for (let i = 0; i < p.count; i++) {
    const x = p.getX(i), y = p.getY(i), z = p.getZ(i);
    const n = 0.75 + vnoise(x * 2.1 + 5, y * 2.1 + z * 1.7) * 0.5;
    p.setXYZ(i, x * n, y * n * 0.7, z * n);
  }
  geo.computeVertexNormals();
  const r = rng(77), list = [];
  for (let z = 22; z > -175; z -= 2.2 + r() * 4) {
    const xs = shoreX(z), xb = edgeX(z) - CF;
    const kind = r();
    const x = kind < 0.5 ? xb - r() * 1.6 : xs + (r() - 0.6) * 2.5;
    const s = kind < 0.5 ? 0.4 + r() * 1.1 : 0.3 + r() * 0.9;
    list.push([x, height(x, z) - s * 0.25, z, s, r() * 6, kind < 0.5]);
  }
  const mesh = new THREE.InstancedMesh(geo, new THREE.MeshStandardMaterial({ roughness: 0.9 }), list.length);
  const m = new THREE.Matrix4(), q = new THREE.Quaternion(), e = new THREE.Euler(), v = new THREE.Vector3(), sc = new THREE.Vector3();
  const cA = col('#7C3A22'), cB = col('#3E3530');
  list.forEach((k, i) => {
    e.set(r() * 0.4, k[4], r() * 0.4); q.setFromEuler(e); v.set(k[0], k[1], k[2]); sc.set(k[3], k[3], k[3] * (0.8 + r() * 0.5));
    m.compose(v, q, sc); mesh.setMatrixAt(i, m);
    mesh.setColorAt(i, (k[5] ? cA : cB).clone().multiplyScalar(0.8 + r() * 0.4));
  });
  mesh.castShadow = true; mesh.receiveShadow = true;
  return mesh;
}

export function buildLand(tier) {
  const group = new THREE.Group();
  const core = new THREE.Mesh(coreTerrain(tier), new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.97 }));
  core.receiveShadow = true; core.castShadow = true;
  group.add(core);

  const outer = new THREE.Mesh(outerTerrain(tier), patch(new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 1 }), { clip: true, outer: true }));
  outer.receiveShadow = true;
  group.add(outer);

  const { landMesh, waterMesh } = skirts();
  const path = pathMeshes(tier);
  group.add(path.mesh, path.curbMesh, wall(), rocks());

  /* Diorama dressing: walnut plinth, brass plate, contact shadow, table */
  const dressing = new THREE.Group();
  dressing.add(landMesh, waterMesh);
  const pw = BOX.x1 - BOX.x0 + 2.4, pd = BOX.z1 - BOX.z0 + 2.4;
  const plinth = new THREE.Mesh(new THREE.BoxGeometry(pw, 1.6, pd), new THREE.MeshStandardMaterial({ color: col('#2E2622'), roughness: 0.55 }));
  plinth.position.set((BOX.x0 + BOX.x1) / 2, BASE - 0.8, (BOX.z0 + BOX.z1) / 2);
  plinth.castShadow = true; plinth.receiveShadow = true;
  const plate = new THREE.Mesh(new THREE.PlaneGeometry(16, 2), new THREE.MeshStandardMaterial({ map: plateTexture('VARKALA CLIFF · KERALA', '8.73° N  76.71° E  —  A WALK, 2013 → 2026'), metalness: 0.6, roughness: 0.35 }));
  plate.position.set(BOX.x1 + 1.21, BASE - 0.8, (BOX.z0 + BOX.z1) / 2 + 60);
  plate.rotation.y = Math.PI / 2;
  const blob = new THREE.Mesh(new THREE.PlaneGeometry(pw * 1.5, pd * 1.25), new THREE.MeshBasicMaterial({ color: 0x000000, alphaMap: blobTexture(), transparent: true, opacity: 0.32, depthWrite: false }));
  blob.rotation.x = -Math.PI / 2; blob.position.set(plinth.position.x + 6, BASE - 1.62, plinth.position.z);
  const catcher = new THREE.Mesh(new THREE.PlaneGeometry(1400, 1400), new THREE.ShadowMaterial({ opacity: 0.16 }));
  catcher.rotation.x = -Math.PI / 2; catcher.position.y = BASE - 1.6; catcher.receiveShadow = true;
  dressing.add(plinth, plate, blob, catcher);

  return { group, dressing, core, outer };
}
