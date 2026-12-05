/* A Kerala coast lighthouse: red and white bands, gallery with railing,
   lantern room, keeper's house with a terracotta roof. Its light wakes at
   dusk and the beam sweeps the sea. */
import * as THREE from 'three';
import { Kit, col, U } from './common.js';
import { ADD } from './atmos.js';

export function buildLighthouse() {
  const group = new THREE.Group();
  const k = new Kit();
  const H = 24, R0 = 2.35, R1 = 1.5, bandH = 3.4;
  const red = col('#B23A2E'), white = col('#F1ECE2'), stone = col('#8F877A');

  // tower: lathe with crisp band edges
  const prof = [new THREE.Vector2(0.01, 0), new THREE.Vector2(R0 + 0.35, 0), new THREE.Vector2(R0 + 0.35, 0.9), new THREE.Vector2(R0 + 0.05, 1.0)];
  const edges = [];
  for (let y = 1.0 + bandH; y < H; y += bandH) edges.push(y);
  const ys = [];
  for (let y = 1.0; y <= H; y += 0.5) ys.push(y);
  edges.forEach((e) => ys.push(e - 0.002, e + 0.002));
  ys.sort((a, b) => a - b);
  ys.forEach((y) => { const t = (y - 1) / (H - 1); prof.push(new THREE.Vector2(R0 - (R0 - R1) * Math.pow(t, 0.9), y)); });
  prof.push(new THREE.Vector2(0.01, H));
  const tower = new THREE.LatheGeometry(prof, 64);
  const tp = tower.attributes.position, tc = new Float32Array(tp.count * 3);
  for (let i = 0; i < tp.count; i++) {
    const y = tp.getY(i);
    const c = y < 1.0 ? stone : Math.floor((y - 1.0) / bandH) % 2 === 0 ? white : red;
    tc[i * 3] = c.r; tc[i * 3 + 1] = c.g; tc[i * 3 + 2] = c.b;
  }
  const towerMesh = new THREE.Mesh(tower, new THREE.MeshStandardMaterial({ roughness: 0.6, vertexColors: true }));
  tower.setAttribute('color', new THREE.BufferAttribute(tc, 3));
  towerMesh.castShadow = true; towerMesh.receiveShadow = true;
  group.add(towerMesh);

  // windows and door
  const dark = col('#2A2522');
  for (let i = 0; i < 5; i++) {
    const y = 4.2 + i * 4.1, a = i * 1.9 + 0.6, rr = R0 - (R0 - R1) * ((y - 1) / (H - 1)) + 0.01;
    k.box(0.36, 0.7, 0.12, dark, Math.cos(a) * rr, y, Math.sin(a) * rr, 0, -a + Math.PI / 2, 0);
  }
  k.box(0.9, 1.7, 0.2, col('#3A2E26'), R0 + 0.32, 0.95 + 0.85, 0, 0, Math.PI / 2, 0);
  // gallery
  const G = H;
  k.cyl(2.45, 2.2, 0.28, 48, col('#3D3936'), 0, G + 0.14, 0);
  for (let i = 0; i < 16; i++) { const a = (i / 16) * Math.PI * 2; k.box(0.12, 0.5, 0.5, col('#3D3936'), Math.cos(a) * 1.75, G - 0.22, Math.sin(a) * 1.75, 0, -a, 0); }
  for (let i = 0; i < 32; i++) { const a = (i / 32) * Math.PI * 2; k.cyl(0.025, 0.025, 0.95, 5, col('#1F1D1C'), Math.cos(a) * 2.3, G + 0.75, Math.sin(a) * 2.3); }
  k.add(new THREE.TorusGeometry(2.3, 0.035, 6, 64), col('#1F1D1C'), 0, G + 1.22, 0, Math.PI / 2, 0, 0);
  k.add(new THREE.TorusGeometry(2.3, 0.02, 6, 64), col('#1F1D1C'), 0, G + 0.75, 0, Math.PI / 2, 0, 0);
  // lantern room
  k.cyl(1.2, 1.25, 0.7, 32, red, 0, G + 0.63, 0);
  for (let i = 0; i < 10; i++) { const a = (i / 10) * Math.PI * 2; k.box(0.06, 1.9, 0.06, col('#1F1D1C'), Math.cos(a) * 1.12, G + 1.95, Math.sin(a) * 1.12); }
  k.cyl(1.26, 1.26, 0.12, 32, col('#1F1D1C'), 0, G + 2.95, 0);
  k.add(new THREE.SphereGeometry(1.3, 32, 12, 0, Math.PI * 2, 0, Math.PI / 2), col('#7E2A22'), 0, G + 2.98, 0);
  k.cyl(0.05, 0.08, 0.7, 8, col('#1F1D1C'), 0, G + 4.6, 0);
  k.add(new THREE.SphereGeometry(0.16, 12, 8), col('#1F1D1C'), 0, G + 5.0, 0);

  // keeper's house + courtyard
  const hx = 7.2, hz = 2.6;
  const wall = col('#EDE6D8'), roofC = [col('#B4532E'), col('#A3482A'), col('#C0613A')];
  k.box(4.6, 3.0, 3.6, wall, hx, 1.5, hz);
  k.box(4.9, 0.3, 3.9, col('#C9BFAE'), hx, 0.15, hz);
  for (const s of [1, -1]) {
    for (let i = 0; i < 6; i++) {
      const t = (i + 0.5) / 6;
      k.box(5.3, 0.08, 0.56, roofC[i % 3], hx, 3.0 + 1.3 * (1 - t) + 0.05, hz + s * 2.3 * t, s * Math.atan2(1.3, 2.3), 0, 0);
    }
  }
  for (const wx of [-1.3, 0, 1.3]) k.box(0.6, 0.9, 0.1, col('#3B4B57'), hx + wx, 1.8, hz + 1.81);
  k.box(0.9, 1.9, 0.1, col('#5B3A26'), hx - 2.31, 0.95, hz, 0, Math.PI / 2, 0);
  // courtyard paving and low white wall ring
  k.cyl(7.6, 7.6, 0.9, 64, col('#CDBFA6'), 4.5, -0.35, 0);
  for (let i = 0; i < 56; i++) {
    const a = (i / 56) * Math.PI * 2;
    if (a > 1.3 && a < 1.95) continue; // gate towards the path
    k.box(0.9, 0.6, 0.3, col('#EAE3D5'), 4.5 + Math.cos(a) * 7.5, 0.35, Math.sin(a) * 7.5, 0, -a + Math.PI / 2, 0);
  }

  const body = new THREE.Mesh(k.build(), new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.7 }));
  body.castShadow = true; body.receiveShadow = true;
  group.add(body);

  // glass
  const glass = new THREE.Mesh(new THREE.CylinderGeometry(1.1, 1.1, 1.85, 32, 1, true),
    new THREE.MeshStandardMaterial({ color: col('#C9D6D6'), roughness: 0.08, metalness: 0.2, transparent: true, opacity: 0.35, emissive: col('#FFC77A'), emissiveIntensity: 0 }));
  glass.position.y = G + 1.95;
  group.add(glass);
  // lamp
  const lamp = new THREE.Mesh(new THREE.SphereGeometry(0.42, 20, 12), new THREE.MeshBasicMaterial({ color: col('#FFE2B0') }));
  lamp.position.y = G + 1.9;
  group.add(lamp);

  // beams: soft additive cones
  const beamMat = new THREE.ShaderMaterial({
    transparent: true, depthWrite: false, ...ADD, side: THREE.DoubleSide,
    uniforms: { uDusk: U.uDusk, uCol: { value: col('#FFD9A0') } },
    vertexShader: /* glsl */`
      varying float vAlong; varying vec3 vN; varying vec3 vV;
      void main(){
        vAlong = clamp(position.x / 70.0, 0.0, 1.0);
        vec4 mv = modelViewMatrix * vec4(position, 1.0);
        vN = normalize(normalMatrix * normal); vV = normalize(-mv.xyz);
        gl_Position = projectionMatrix * mv;
      }`,
    fragmentShader: /* glsl */`
      uniform float uDusk; uniform vec3 uCol; varying float vAlong; varying vec3 vN; varying vec3 vV;
      void main(){
        float f = pow(abs(dot(normalize(vN), normalize(vV))), 2.0);
        float a = pow(1.0 - vAlong, 2.2) * f * smoothstep(0.0, 0.04, vAlong) * uDusk * 0.55;
        gl_FragColor = vec4(uCol * a, 0.0);
      }`,
  });
  const beamGeo = new THREE.CylinderGeometry(0.3, 7.5, 70, 32, 1, true);
  beamGeo.translate(0, -35, 0);
  beamGeo.rotateZ(Math.PI / 2);
  const beams = new THREE.Group();
  const b1 = new THREE.Mesh(beamGeo, beamMat), b2 = new THREE.Mesh(beamGeo, beamMat);
  b2.rotation.y = Math.PI;
  beams.add(b1, b2);
  beams.position.y = G + 1.9;
  beams.rotation.z = -0.04;
  group.add(beams);

  return {
    group, glass, lamp, beams, top: G + 1.9,
    update(t, dusk) {
      beams.rotation.y = t * 0.55;
      glass.material.emissiveIntensity = dusk * 2.2;
      const v = 0.6 + dusk * 9;
      lamp.material.color.setRGB(1.0 * v, 0.86 * v, 0.62 * v);
      beams.visible = dusk > 0.01;
    },
  };
}
