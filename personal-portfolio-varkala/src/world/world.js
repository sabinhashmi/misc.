/* Assembles the scene and drives light, time of day and the diorama state. */
import * as THREE from 'three';
import * as L from './land.js';
import { buildLand, BOX, height, pathX, edgeX } from './land.js';
import { buildPlants, bananaGeometry } from './plants.js';
import { buildShack } from './shacks.js';
import { buildLighthouse } from './lighthouse.js';
import { buildSky, buildSea, buildBoats, buildBirds, buildGlows, SKY } from './atmos.js';
import { U, col, Kit, rng, smooth, lerp, V3 } from './common.js';
import { setAniso } from './textures.js';

export const SHACK_Z = [-4, -27, -50, -73, -96];
export const LH = { z: -141, x: edgeX(-141) + 5.0 };

/* Golden hour → sunset → blue hour. Colours are sRGB hex, converted to linear. */
const PAL = [
  { t: 0.0, el: 12, sun: '#FFDDB4', si: 3.4, zen: '#8AB0D0', hor: '#F6DDBC', glow: '#FFB574', hs: '#D2DCE8', hg: '#9A7A5C', hi: 1.55, exp: 1.12, water: 1.0 },
  { t: 0.45, el: 6.5, sun: '#FFC48E', si: 3.1, zen: '#7898C2', hor: '#F6CA9E', glow: '#FF9C58', hs: '#CCCEDC', hg: '#8E6C52', hi: 1.4, exp: 1.16, water: 0.9 },
  { t: 0.75, el: 1.4, sun: '#FF8C55', si: 2.1, zen: '#5B6EA0', hor: '#F0A07C', glow: '#FF7A46', hs: '#B2AECA', hg: '#765646', hi: 1.15, exp: 1.22, water: 0.68 },
  { t: 1.0, el: -4.5, sun: '#FF7556', si: 0.0, zen: '#2E3D69', hor: '#C28C90', glow: '#A0627A', hs: '#7383AE', hg: '#40363C', hi: 0.95, exp: 1.5, water: 0.45 },
].map((k) => ({ ...k, sun: col(k.sun), zen: col(k.zen), hor: col(k.hor), glow: col(k.glow), hs: col(k.hs), hg: col(k.hg) }));

function palette(t, out) {
  let i = 0;
  while (i < PAL.length - 2 && t > PAL[i + 1].t) i++;
  const a = PAL[i], b = PAL[i + 1], f = smooth(0, 1, (t - a.t) / (b.t - a.t));
  for (const k of ['el', 'si', 'hi', 'exp', 'water']) out[k] = lerp(a[k], b[k], f);
  for (const k of ['sun', 'zen', 'hor', 'glow', 'hs', 'hg']) (out[k] ||= new THREE.Color()).copy(a[k]).lerp(b[k], f);
  return out;
}

export function makePath() {
  const pts = [], cum = [];
  let s = 0;
  for (let z = 24; z >= -127; z -= 0.4) {
    const x = pathX(z), p = new V3(x, height(x, z) + 0.05, z);
    if (pts.length) s += p.distanceTo(pts[pts.length - 1]);
    pts.push(p); cum.push(s);
  }
  const at = (d, out) => {
    d = Math.max(0, Math.min(s, d));
    let lo = 0, hi = cum.length - 1;
    while (hi - lo > 1) { const m = (lo + hi) >> 1; if (cum[m] < d) lo = m; else hi = m; }
    const f = (d - cum[lo]) / Math.max(1e-6, cum[hi] - cum[lo]);
    return out.copy(pts[lo]).lerp(pts[hi], f);
  };
  const sAtZ = (z) => { let best = 0; for (let i = 0; i < pts.length; i++) if (Math.abs(pts[i].z - z) < Math.abs(pts[best].z - z)) best = i; return cum[best]; };
  return { pts, cum, len: s, at, sAtZ };
}

export async function buildWorld(renderer, tier, chapters, progress) {
  setAniso(Math.min(8, renderer.capabilities.getMaxAnisotropy()));
  const scene = new THREE.Scene();
  scene.fog = new THREE.FogExp2(0xffffff, 0);
  const tick = () => new Promise((r) => setTimeout(r, 0));

  progress(0.06, 'Laying the laterite');
  await tick();
  const land = buildLand(tier);
  scene.add(land.group, land.dressing);

  progress(0.28, 'Building the cafés');
  await tick();
  const shacks = [], bulbs = [];
  const r = rng(8);
  chapters.forEach((ch, i) => {
    const z = SHACK_Z[i];
    const s = buildShack({ ...ch.shack, board: ch.board, chalk: ch.chalk }, 100 + i);
    const dx = pathX(z - 1) - pathX(z + 1);
    const yaw = Math.atan2(-2, -dx);
    const fx = Math.sin(yaw), fz = Math.cos(yaw); // front normal (towards the path)
    const off = 1.4 + 1.5 + s.D / 2 + 0.25;
    const x = pathX(z) - fx * off, zz = z - fz * off;
    let y = Infinity;
    for (const [a, b] of [[-1, -1], [1, -1], [-1, 1], [1, 1], [0, 0]]) y = Math.min(y, height(x + a * 2.4, zz + b * 2.4));
    s.group.position.set(x, y + 0.05, zz);
    s.group.rotation.y = yaw;
    scene.add(s.group);
    s.group.updateMatrixWorld(true);
    s.bulbs.forEach((b) => bulbs.push(b.clone().applyMatrix4(s.group.matrixWorld)));
    const focus = new V3(0, s.F + 1.7, s.D / 2).applyMatrix4(s.group.matrixWorld);
    shacks.push({ x, z: zz, yaw, W: s.W, D: s.D, group: s.group, focus });
  });

  const lh = buildLighthouse();
  lh.group.position.set(LH.x, height(LH.x, LH.z) - 0.1, LH.z);
  scene.add(lh.group);

  const occupied = (x, z, rad) => {
    if (Math.abs(x - pathX(z)) < 1.45 + rad) return true;
    if (x < edgeX(z) + 2.1) return true;
    for (const s of shacks) {
      const dx = x - s.x, dz = z - s.z;
      const lx = dx * Math.cos(s.yaw) - dz * Math.sin(s.yaw), lz = dx * Math.sin(s.yaw) + dz * Math.cos(s.yaw);
      if (Math.abs(lx) < s.W / 2 + 0.9 + rad && Math.abs(lz) < s.D / 2 + 1.6 + rad) return true;
    }
    if ((x - LH.x - 4.5) ** 2 + (z - LH.z) ** 2 < (8.2 + rad) ** 2) return true;
    return false;
  };

  progress(0.5, 'Planting the palms');
  await tick();
  const plants = buildPlants(tier, L, occupied);
  scene.add(plants.group);

  // bananas behind / beside the cafés
  const banList = [];
  shacks.forEach((s) => {
    for (const [lx, lz] of [[-s.W / 2 - 1.3, -0.6], [s.W / 2 + 1.2, -1.2], [-s.W / 2 - 0.9, -s.D / 2 - 1.2], [s.W / 2 + 0.4, -s.D / 2 - 1.5]]) {
      const c = Math.cos(s.yaw), sn = Math.sin(s.yaw);
      const x = s.x + lx * c + lz * sn, z = s.z - lx * sn + lz * c;
      banList.push({ x, y: height(x, z) - 0.05, z, yaw: r() * 6.28, s: 0.9 + r() * 0.5 });
    }
  });
  scene.add(plants.instanced(bananaGeometry(4), plants.leafMat({}), banList));

  // lamp posts on the seaward side of the path
  const lk = new Kit(), lampC = col('#56685E');
  for (let z = 8; z > -124; z -= 13) {
    const x = pathX(z) - 1.85, y = height(x, z);
    lk.cyl(0.04, 0.06, 3.3, 8, lampC, x, y + 1.65, z);
    lk.box(0.5, 0.05, 0.05, lampC, x + 0.22, y + 3.25, z);
    lk.cyl(0.09, 0.06, 0.16, 8, lampC, x + 0.45, y + 3.15, z);
    bulbs.push(Object.assign(new V3(x + 0.45, y + 2.98, z), { size: 2.2 }));
  }
  const lamps = new THREE.Mesh(lk.build(), new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.5, metalness: 0.3 }));
  lamps.castShadow = true;
  scene.add(lamps);

  progress(0.72, 'Filling the sea');
  await tick();
  const sky = buildSky();
  const sea = buildSea();
  const boats = buildBoats(L);
  const birds = buildBirds();
  const glows = buildGlows(bulbs);
  scene.add(sky, sea, boats.group, birds.mesh, glows);

  // lights
  const sun = new THREE.DirectionalLight(0xffffff, 3);
  sun.castShadow = true;
  sun.shadow.mapSize.set(tier.shadow, tier.shadow);
  sun.shadow.bias = -0.0004;
  sun.shadow.normalBias = 0.035;
  sun.shadow.radius = 3;
  sun.shadow.camera.near = 1; sun.shadow.camera.far = 900;
  scene.add(sun, sun.target);
  const hemi = new THREE.HemisphereLight(0xffffff, 0x886644, 1);
  scene.add(hemi);

  const P = {}, sunDir = new V3(), tmp = new V3(), core = new THREE.Vector4(BOX.x0, BOX.x1, BOX.z0, BOX.z1);
  const HUGE = 4000;
  U.uCore.value.set(BOX.x0 + 1, BOX.x1 - 1, BOX.z0 + 1, BOX.z1 - 1);
  const shadowC = new V3();

  const world = {
    scene, shacks, lighthouse: lh, sky, sea, glows, path: makePath(), P,
    update(st, camera, t) {
      U.uTime.value = t;
      palette(st.tod, P);
      const el = THREE.MathUtils.degToRad(P.el);
      sunDir.set(-Math.cos(el) * 0.86, Math.sin(el), -Math.cos(el) * 0.5).normalize();
      SKY.uSunDir.value.copy(sunDir);
      SKY.uZenith.value.copy(P.zen); SKY.uHorizon.value.copy(P.hor); SKY.uGlow.value.copy(P.glow);
      SKY.uSunI.value = P.si / 3.3;
      SKY.uDiorama.value = st.diorama;
      SKY.uWaterL.value = P.water;
      U.uSunCol.value.copy(P.sun).multiplyScalar(P.si / 3.3);
      tmp.copy(sunDir).transformDirection(camera.matrixWorldInverse);
      U.uSunView.value.copy(tmp);
      const dusk = smooth(0.62, 0.95, st.tod);
      U.uDusk.value = dusk;
      sea.material.uniforms.uFoam.value.setRGB(0.95, 0.9, 0.86).multiplyScalar(0.35 + 0.65 * P.water);

      sun.color.copy(P.sun);
      sun.intensity = P.si * smooth(-3, 1.5, P.el);
      hemi.color.copy(P.hs); hemi.groundColor.copy(P.hg); hemi.intensity = P.hi;

      // fog: none in the diorama, haze on the walk
      scene.fog.color.copy(P.hor).lerp(P.zen, 0.15);
      scene.fog.density = st.fog;
      SKY.uFogD.value = st.fog;

      // diorama clip box opens into the world
      const e = st.expand * st.expand;
      U.uClip.value.set(lerp(core.x, -HUGE, e), lerp(core.y, HUGE, e), lerp(core.z, -HUGE, e), lerp(core.w, HUGE, e));
      land.dressing.visible = st.expand < 0.015;

      // shadow frustum: whole slab in the diorama, tight around the walker later
      const half = lerp(150, 46, st.walkW);
      shadowC.set(lerp(-4, st.focus.x, st.walkW), 0, lerp(-70, st.focus.z, st.walkW));
      shadowC.y = lerp(0, st.focus.y, st.walkW);
      const texel = (half * 2) / tier.shadow;
      shadowC.x = Math.round(shadowC.x / texel) * texel; shadowC.z = Math.round(shadowC.z / texel) * texel;
      sun.target.position.copy(shadowC);
      sun.position.copy(shadowC).addScaledVector(sunDir, 400);
      const sc = sun.shadow.camera;
      if (sc.right !== half) { sc.left = -half; sc.right = half; sc.top = half; sc.bottom = -half; sc.updateProjectionMatrix(); }

      sky.position.copy(camera.position);
      lh.update(t, dusk);
      boats.update(t);
      birds.update(t, camera.position);
      return P;
    },
  };
  progress(0.9, 'Waiting for the sun');
  await tick();
  return world;
}
