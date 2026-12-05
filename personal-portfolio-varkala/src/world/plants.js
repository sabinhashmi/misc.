/* Coconut palms, banana plants, bougainvillea and grass. All geometry is
   built leaf by leaf, then instanced. Wind and back-light are in shader. */
import * as THREE from 'three';
import { Soup, V3, col, rng, patch, smooth, vnoise } from './common.js';

const UP = new V3(0, 1, 0);

/* ---- coconut palm ------------------------------------------------------ */
function palmGeometry({ H = 9, lean = 1.6, F = 15, NL = 24, seed = 1, far = false }) {
  const r = rng(seed), S = new Soup();
  const trunkA = col('#857A68'), trunkB = col('#5E5040'), trunkTop = col('#6A5638');
  const T = new V3(lean, H, (r() - 0.5) * 0.4);
  const ctrl = new V3(lean * 0.78, H * 0.45, 0);
  const bez = (t, o) => {
    const u = 1 - t;
    return o.set(0, 0, 0).addScaledVector(ctrl, 2 * u * t).addScaledVector(T, t * t).add(new V3(0, 0, 0));
  };
  const nT = far ? 6 : 16, nR = far ? 5 : 8;
  const rings = [];
  for (let i = 0; i <= nT; i++) {
    const t = i / nT, c = bez(t, new V3());
    const c2 = bez(Math.min(1, t + 0.01), new V3()), c1 = bez(Math.max(0, t - 0.01), new V3());
    const tan = c2.sub(c1).normalize();
    const side = new V3().crossVectors(tan, new V3(0, 0, 1)).normalize();
    const bin = new V3().crossVectors(side, tan).normalize();
    const rad = 0.19 + 0.06 * (1 - t) + 0.17 * Math.exp(-t * 14);
    const ring = [];
    for (let j = 0; j <= nR; j++) {
      const a = (j / nR) * Math.PI * 2;
      const n = side.clone().multiplyScalar(Math.cos(a)).addScaledVector(bin, Math.sin(a));
      const wob = 1 + (vnoise(t * 30 + seed, j) - 0.5) * 0.08;
      ring.push({ p: c.clone().addScaledVector(n, rad * wob), n, t });
    }
    rings.push(ring);
  }
  for (let i = 0; i < nT; i++) for (let j = 0; j < nR; j++) {
    const a = rings[i][j], b = rings[i][j + 1], c = rings[i + 1][j], d = rings[i + 1][j + 1];
    const ca = trunkB.clone().lerp(trunkA, smooth(0, 0.25, a.t)).lerp(trunkTop, smooth(0.85, 1, a.t));
    const cc = trunkB.clone().lerp(trunkA, smooth(0, 0.25, c.t)).lerp(trunkTop, smooth(0.85, 1, c.t));
    if (a.t < 0.06) ca.multiplyScalar(0.55);
    const sa = Math.pow(a.t, 1.5) * 0.7, sc = Math.pow(c.t, 1.5) * 0.7;
    S.tri(a.p, c.p, b.p, ca, cc, ca, sa, sc, sa, a.n, c.n, b.n);
    S.tri(b.p, c.p, d.p, ca, cc, cc, sa, sc, sc, b.n, c.n, d.n);
  }
  // crown boot
  if (!far) {
    const boot = col('#5A4630');
    for (let j = 0; j < 7; j++) {
      const a0 = (j / 7) * Math.PI * 2, a1 = ((j + 1) / 7) * Math.PI * 2;
      const p0 = T.clone().add(new V3(Math.cos(a0) * 0.3, -0.55, Math.sin(a0) * 0.3));
      const p1 = T.clone().add(new V3(Math.cos(a1) * 0.3, -0.55, Math.sin(a1) * 0.3));
      const q = T.clone().add(new V3(0, 0.15, 0));
      S.tri(p0, p1, q, boot, boot, boot, 0.7, 0.7, 0.72);
    }
  }
  // fronds
  const young = col('#6F8B2F'), mature = col('#46661F'), old = col('#9A8540'), dead = col('#7A5A2E');
  const rachisC = col('#7B7838');
  for (let k = 0; k < F; k++) {
    const frac = k / (F - 1);
    const az = k * 2.39996 + r() * 0.3;
    const rise = 1.0 - frac * 1.75 + (r() - 0.5) * 0.25;
    const age = frac;
    const L = (3.3 + r() * 0.9) * Math.pow(H / 9, 0.3);
    const dir = new V3(Math.cos(az), 0, Math.sin(az));
    const side = new V3(-dir.z, 0, dir.x);
    const base = T.clone().addScaledVector(dir, 0.15);
    const N = NL, pts = [];
    for (let i = 0; i <= N; i++) {
      const u = i / N;
      pts.push(base.clone().addScaledVector(dir, u * L).add(new V3(0, (rise * u - (0.5 + age * 0.45) * u * u) * L * 0.75, 0)));
    }
    const leafC = age > 0.9 ? (r() < 0.5 ? dead : old) : age > 0.78 ? old.clone().lerp(mature, 0.5) : young.clone().lerp(mature, smooth(0.1, 0.6, age));
    const sw0 = 0.72;
    for (let i = 0; i < N; i++) {
      const a = pts[i], b = pts[i + 1];
      const w = 0.035 * (1 - i / N) + 0.01;
      const a0 = a.clone().addScaledVector(side, -w), a1 = a.clone().addScaledVector(side, w);
      const b0 = b.clone().addScaledVector(side, -w), b1 = b.clone().addScaledVector(side, w);
      const s0 = sw0 + (i / N) * 0.45, s1 = sw0 + ((i + 1) / N) * 0.45;
      S.tri(a0, a1, b1, rachisC, rachisC, rachisC, s0, s0, s1);
      S.tri(a0, b1, b0, rachisC, rachisC, rachisC, s0, s1, s1);
    }
    for (let i = 2; i <= N; i++) {
      const u = i / N, p = pts[i];
      const t = pts[Math.min(i + 1, N)].clone().sub(pts[i - 1]).normalize();
      const len = (0.15 + 1.0 * Math.sin(Math.PI * Math.min(1, (u - 0.04) / 0.98))) * (L / 3.8) * (0.85 + r() * 0.3);
      const ww = far ? 0.16 : 0.07;
      for (const sd of [-1, 1]) {
        const ld = side.clone().multiplyScalar(sd).addScaledVector(t, 0.5).add(new V3(0, -0.42 - age * 0.35 - r() * 0.15, 0)).normalize();
        const tip = p.clone().addScaledVector(ld, len).add(new V3(0, -len * 0.22, 0));
        const mid = p.clone().addScaledVector(ld, len * 0.5).add(new V3(0, -len * 0.04, 0));
        const b0 = p.clone().addScaledVector(t, -ww * 0.4), b1 = p.clone().addScaledVector(t, ww * 0.4);
        const m0 = mid.clone().addScaledVector(t, -ww * 0.5), m1 = mid.clone().addScaledVector(t, ww * 0.5);
        const cb = leafC.clone().multiplyScalar(0.72 + r() * 0.12);
        const ct = leafC.clone().multiplyScalar(1.0 + r() * 0.18).lerp(col('#B7B054'), 0.12);
        const s = sw0 + u * 0.45;
        S.tri(b0, b1, m1, cb, cb, ct, s, s, s + 0.05);
        S.tri(b0, m1, m0, cb, ct, ct, s, s + 0.05, s + 0.05);
        S.tri(m0, m1, tip, ct, ct, ct, s + 0.05, s + 0.05, s + 0.1);
      }
    }
  }
  // coconuts
  if (!far) {
    const nut = new THREE.IcosahedronGeometry(0.16, 0);
    const np = nut.attributes.position, nn = nut.attributes.normal;
    const nc = [col('#5F5D24'), col('#7C6A2C'), col('#4E5A20')];
    const cnt = 4 + Math.floor(r() * 4);
    for (let k = 0; k < cnt; k++) {
      const a = r() * Math.PI * 2;
      const o = T.clone().add(new V3(Math.cos(a) * 0.27, -0.32 - r() * 0.14, Math.sin(a) * 0.27));
      const c = nc[k % 3];
      for (let i = 0; i < np.count; i += 3) {
        const v = [0, 1, 2].map((q) => new V3(np.getX(i + q), np.getY(i + q) * 1.15, np.getZ(i + q)).add(o));
        const n = [0, 1, 2].map((q) => new V3(nn.getX(i + q), nn.getY(i + q), nn.getZ(i + q)));
        S.tri(v[0], v[1], v[2], c, c, c, 0.72, 0.72, 0.72, n[0], n[1], n[2]);
      }
    }
  }
  return S.geometry();
}

/* ---- banana plant ------------------------------------------------------ */
function bananaGeometry(seed) {
  const r = rng(seed), S = new Soup();
  const stem = col('#6E7A3A'), leafA = col('#5E8A2C'), leafB = col('#86A845'), brown = col('#8C7440');
  const h = 1.5 + r() * 0.5;
  for (let j = 0; j < 6; j++) {
    const a0 = (j / 6) * Math.PI * 2, a1 = ((j + 1) / 6) * Math.PI * 2;
    const p = (a, y, rad) => new V3(Math.cos(a) * rad, y, Math.sin(a) * rad);
    S.tri(p(a0, 0, 0.14), p(a1, 0, 0.14), p(a1, h, 0.09), stem, stem, stem, 0, 0, 0.5, p(a0, 0, 1).normalize(), p(a1, 0, 1).normalize(), p(a1, 0, 1).normalize());
    S.tri(p(a0, 0, 0.14), p(a1, h, 0.09), p(a0, h, 0.09), stem, stem, stem, 0, 0.5, 0.5, p(a0, 0, 1).normalize(), p(a1, 0, 1).normalize(), p(a0, 0, 1).normalize());
  }
  const NLv = 7;
  for (let k = 0; k < NLv; k++) {
    const az = k * 2.4 + r() * 0.4, dir = new V3(Math.cos(az), 0, Math.sin(az)), side = new V3(-dir.z, 0, dir.x);
    const L = 1.4 + r() * 0.6, up = 0.9 - k * 0.12;
    const base = new V3(0, h, 0);
    const seg = 7, pts = [];
    for (let i = 0; i <= seg; i++) { const u = i / seg; pts.push(base.clone().addScaledVector(dir, u * L).add(new V3(0, (up * u - 0.8 * u * u) * L, 0))); }
    const lc = k > 5 ? brown : leafA.clone().lerp(leafB, r());
    for (let i = 0; i < seg; i++) {
      const u0 = i / seg, u1 = (i + 1) / seg;
      const w0 = 0.32 * Math.sin(Math.PI * Math.min(1, u0 * 1.1 + 0.05)), w1 = 0.32 * Math.sin(Math.PI * Math.min(1, u1 * 1.1 + 0.05));
      for (const sd of [-1, 1]) {
        const a = pts[i], b = pts[i + 1];
        const ae = a.clone().addScaledVector(side, sd * w0).add(new V3(0, -w0 * 0.25, 0));
        const be = b.clone().addScaledVector(side, sd * w1).add(new V3(0, -w1 * 0.25, 0));
        const s0 = 0.6 + u0 * 0.6, s1 = 0.6 + u1 * 0.6;
        const ce = lc.clone().multiplyScalar(1.12);
        S.tri(a, b, be, lc, lc, ce, s0, s1, s1);
        S.tri(a, be, ae, lc, ce, ce, s0, s1, s0);
      }
    }
  }
  return S.geometry();
}

/* ---- leafy bush (some flowering magenta: bougainvillea) ---------------- */
function bushGeometry(seed, flowers) {
  const r = rng(seed), S = new Soup();
  const g1 = col('#3F5A22'), g2 = col('#58742E'), mag = col('#C23A7A'), mag2 = col('#D9579A');
  const n = 230;
  for (let i = 0; i < n; i++) {
    const u = r() * 2 - 1, a = r() * Math.PI * 2, s = Math.sqrt(1 - u * u);
    const nrm = new V3(s * Math.cos(a), Math.abs(u) * 0.8 + 0.2, s * Math.sin(a)).normalize();
    const c = nrm.clone().multiplyScalar(0.75 + r() * 0.3).multiply(new V3(1, 0.75, 1)).add(new V3(0, 0.55, 0));
    const t1 = new V3().crossVectors(nrm, new V3(r() - 0.5, r() - 0.5, r() - 0.5)).normalize();
    const t2 = new V3().crossVectors(nrm, t1).normalize();
    const sz = 0.09 + r() * 0.08;
    const isF = flowers && r() < 0.5 && nrm.y > -0.1;
    const cc = isF ? mag.clone().lerp(mag2, r()) : g1.clone().lerp(g2, r());
    const p0 = c.clone().addScaledVector(t1, -sz), p1 = c.clone().addScaledVector(t2, sz * 0.6), p2 = c.clone().addScaledVector(t1, sz), p3 = c.clone().addScaledVector(t2, -sz * 0.6);
    const sw = 0.35 + c.y * 0.3;
    S.tri(p0, p1, p2, cc, cc, cc, sw, sw, sw);
    S.tri(p0, p2, p3, cc, cc, cc, sw, sw, sw);
  }
  // dark core so there are no holes
  const core = new THREE.IcosahedronGeometry(0.72, 1);
  const cp = core.attributes.position, cn = core.attributes.normal, dc = col('#2C3F18');
  for (let i = 0; i < cp.count; i += 3) {
    const v = [0, 1, 2].map((q) => new V3(cp.getX(i + q), cp.getY(i + q) * 0.75 + 0.55, cp.getZ(i + q)));
    const nn = [0, 1, 2].map((q) => new V3(cn.getX(i + q), cn.getY(i + q), cn.getZ(i + q)));
    S.tri(v[0], v[1], v[2], dc, dc, dc, 0.2, 0.2, 0.2, nn[0], nn[1], nn[2]);
  }
  return S.geometry();
}

/* ---- grass tuft ------------------------------------------------------- */
function tuftGeometry() {
  const r = rng(3), S = new Soup();
  const base = col('#4E5A26'), tipA = col('#B3A15E'), tipB = col('#8E9446');
  for (let i = 0; i < 9; i++) {
    const a = r() * Math.PI * 2, h = 0.3 + r() * 0.45, lean = 0.1 + r() * 0.25;
    const d = new V3(Math.cos(a), 0, Math.sin(a)), s = new V3(-d.z, 0, d.x);
    const o = d.clone().multiplyScalar(r() * 0.12);
    const w = 0.03;
    const b0 = o.clone().addScaledVector(s, -w), b1 = o.clone().addScaledVector(s, w);
    const tip = o.clone().addScaledVector(d, lean).add(new V3(0, h, 0));
    S.tri(b0, b1, tip, base, base, r() < 0.5 ? tipA : tipB, 0, 0, 1);
  }
  return S.geometry();
}

/* ---- placement -------------------------------------------------------- */
/* Instanced meshes split into spatial chunks so the renderer can frustum-
   cull them (for the camera and for the shadow map). */
function instanced(geo, mat, list, { cast = true, chunk = 26 } = {}) {
  const group = new THREE.Group();
  const buckets = new Map();
  for (const it of list) {
    const key = Math.floor(it.z / chunk) + ':' + Math.floor(it.x / (chunk * 2));
    if (!buckets.has(key)) buckets.set(key, []);
    buckets.get(key).push(it);
  }
  const m = new THREE.Matrix4(), q = new THREE.Quaternion(), e = new THREE.Euler(), p = new V3(), s = new V3();
  for (const items of buckets.values()) {
    const mesh = new THREE.InstancedMesh(geo, mat, items.length);
    items.forEach((it, i) => {
      e.set(it.tilt || 0, it.yaw, 0); q.setFromEuler(e); p.set(it.x, it.y, it.z); s.set(it.s, it.sy || it.s, it.s);
      m.compose(p, q, s); mesh.setMatrixAt(i, m);
    });
    mesh.castShadow = cast; mesh.receiveShadow = true;
    mesh.computeBoundingSphere();
    group.add(mesh);
  }
  return group;
}

export function buildPlants(tier, L, occupied) {
  const { height, pathX, edgeX, shoreX, BOX } = L;
  const group = new THREE.Group();
  const r = rng(2024);
  const dens = tier.palms;

  const leafMat = (opts) => patch(new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.82, side: THREE.DoubleSide, ...opts }), { wind: 0.32, trans: 0.55 });
  const outerLeaf = patch(new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.85, side: THREE.DoubleSide }), { wind: 0.32, trans: 0.4, clip: true, outer: true });

  // near palms: 4 variants
  const variants = [
    { H: 9.5, lean: 1.8, seed: 3 }, { H: 11, lean: 2.6, seed: 7 }, { H: 8, lean: 1.0, seed: 11 }, { H: 12, lean: 3.2, seed: 19 },
  ].map((v) => palmGeometry({ ...v, F: tier.mobile ? 12 : 16, NL: tier.mobile ? 14 : 20 }));
  const lists = variants.map(() => []);
  const placed = [];
  const tryPalm = (x, z, minD, yawFn) => {
    if (occupied(x, z, 1.6)) return false;
    for (const p of placed) if ((p[0] - x) ** 2 + (p[1] - z) ** 2 < minD * minD) return false;
    placed.push([x, z]);
    const v = Math.floor(r() * variants.length);
    lists[v].push({ x, y: height(x, z) - 0.15, z, yaw: yawFn(), s: 0.82 + r() * 0.35, tilt: 0 });
    return true;
  };
  const seaYaw = () => Math.PI + (r() - 0.5) * 1.6;   // lean towards the sea
  // seaward strip between wall and path
  for (let z = 24; z > -132; z -= 2.5 + r() * 3) {
    const e = edgeX(z), px = pathX(z);
    const x = e + 2.6 + r() * Math.max(0.2, px - 1.9 - (e + 2.6));
    if (r() < 0.78 * dens + 0.1) tryPalm(x, z, 4.2, seaYaw);
  }
  // inland
  const nIn = Math.round(150 * dens);
  for (let i = 0, tries = 0; i < nIn && tries < 4000; tries++) {
    const z = 24 - r() * 170;
    const px = pathX(z);
    const x = px + 2.2 + Math.pow(r(), 1.4) * (BOX.x1 - 1.5 - px - 2.2);
    if (tryPalm(x, z, 3.0, () => r() * Math.PI * 2)) i++;
  }
  // a few on the beach below the cliff
  for (let z = 20; z > -125; z -= 9 + r() * 10) {
    const xb = edgeX(z) - 2.4 - 1.2 - r() * 1.5;
    if (xb > shoreX(z) + 1.2) tryPalm(xb, z, 5, seaYaw);
  }
  const palmMat = leafMat({});
  variants.forEach((g, i) => group.add(instanced(g, palmMat, lists[i])));

  // far palms (outer world, revealed later)
  const farG = palmGeometry({ H: 10, lean: 1.6, F: 8, NL: 5, seed: 5, far: true });
  const farList = [];
  const nFar = Math.round(950 * dens);
  for (let i = 0; i < nFar; i++) {
    let x, z;
    const k = r();
    if (k < 0.62) { z = 40 - r() * 380; x = BOX.x1 + 1 + Math.pow(r(), 2.2) * 170; }
    else { z = BOX.z0 - 2 - r() * 260; const e = edgeX(z); x = e + 3 + r() * 140; }
    const y = height(x, z);
    if (y < 2) continue;
    farList.push({ x, y: y - 0.2, z, yaw: r() * 6.28, s: 0.8 + r() * 0.5 });
  }
  group.add(instanced(farG, outerLeaf, farList, { cast: false, chunk: 60 }));

  // bushes (some bougainvillea), near shacks and along the wall
  const bushG = [bushGeometry(1, false), bushGeometry(2, true)];
  const bl = [[], []];
  const nB = Math.round(260 * dens);
  for (let i = 0, t = 0; i < nB && t < 5000; t++) {
    const z = 24 - r() * 160;
    const e = edgeX(z), px = pathX(z);
    const k = r();
    const x = k < 0.35 ? e + 2.15 + r() * 0.6 : px + 1.8 + Math.pow(r(), 2) * 22;
    if (occupied(x, z, 0.9)) continue;
    const flower = k > 0.35 && r() < 0.28;
    bl[flower ? 1 : 0].push({ x, y: height(x, z) - 0.1, z, yaw: r() * 6.28, s: 0.7 + r() * 0.7, sy: 0.6 + r() * 0.5 });
    i++;
  }
  const bushMat = leafMat({});
  bushG.forEach((g, i) => group.add(instanced(g, bushMat, bl[i], { cast: false })));

  // grass
  const tuft = tuftGeometry();
  const gl = [];
  const nG = Math.round(4200 * tier.grass);
  for (let i = 0, t = 0; i < nG && t < nG * 4; t++) {
    const z = 24 - r() * 165;
    const e = edgeX(z), px = pathX(z);
    const x = r() < 0.5 ? px + (r() < 0.5 ? -1 : 1) * (1.55 + Math.pow(r(), 2) * 3) : e + 1.2 + r() * 26;
    if (x < e + 0.6 || Math.abs(x - px) < 1.55 || occupied(x, z, 0.3)) continue;
    gl.push({ x, y: height(x, z) - 0.03, z, yaw: r() * 6.28, s: 0.8 + r() * 0.8 });
    i++;
  }
  const grassMat = patch(new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.9, side: THREE.DoubleSide }), { wind: 0.12, trans: 0.4 });
  group.add(instanced(tuft, grassMat, gl, { cast: false, chunk: 18 }));

  return { group, bananaGeometry, instanced, leafMat };
}

export { bananaGeometry };
