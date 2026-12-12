// Renders the SignVoice sign recordings (signvoice/assets/signs/sign_demos.json)
// with a VRM character, frame by frame, for render.mjs to save.
//
// Retargeting: every recorded frame gives 3D points for the shoulders, elbows,
// wrists and 21 points per hand. Each bone of the character's normalized
// humanoid rig is turned so it points the way the matching recorded segment
// points (upper arm, forearm, hand with its twist, then each finger joint).
// Only directions are used, so the character's own proportions are kept.
//
// Axes of the recordings: x to the viewer's right, y down, z towards the
// viewer. The character faces the camera, so in three.js: X = x, Y = -y,
// Z = z.

import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { VRMLoaderPlugin, VRMUtils } from './vendor/three-vrm/lib/three-vrm.module.js';

const SIZE = 384;

const renderer = new THREE.WebGLRenderer({
  antialias: true,
  alpha: true,
  preserveDrawingBuffer: true,
});
renderer.setPixelRatio(2);
renderer.setSize(SIZE, SIZE);
renderer.outputColorSpace = THREE.SRGBColorSpace;
renderer.setClearColor(0x000000, 0);
document.body.appendChild(renderer.domElement);

const scene = new THREE.Scene();
const camera = new THREE.PerspectiveCamera(20, 1, 0.05, 20);
// The lights ride with the camera, so every angle is lit like the front
// view: key light above and to the left of the camera.
const keyLight = new THREE.DirectionalLight(0xffffff, Math.PI * 0.9);
keyLight.position.set(-1.2, 1.6, 0.4);
camera.add(keyLight);
scene.add(camera);
scene.add(new THREE.AmbientLight(0xffffff, Math.PI * 0.55));
// Her eyes stay on someone standing in front of her, whichever way the
// camera goes round.
const viewer = new THREE.Object3D();
scene.add(viewer);

let vrm = null;
let demos = null;
let poseTarget = null;

const bone = (name) => vrm.humanoid.getNormalizedBoneNode(name);
const wp = (b) => b.getWorldPosition(new THREE.Vector3());

// Pose point order in sign_demos.json (pose_points).
const P = {
  nose: 0, leftEye: 1, rightEye: 2, mouthL: 3, mouthR: 4,
  leftShoulder: 5, rightShoulder: 6, leftElbow: 7, rightElbow: 8,
  leftWrist: 9, rightWrist: 10,
};

// Fingers: recorded points and the bones they drive.
const FINGERS = [
  { points: [1, 2, 3, 4], bones: ['ThumbMetacarpal', 'ThumbProximal', 'ThumbDistal'] },
  { points: [5, 6, 7, 8], bones: ['IndexProximal', 'IndexIntermediate', 'IndexDistal'] },
  { points: [9, 10, 11, 12], bones: ['MiddleProximal', 'MiddleIntermediate', 'MiddleDistal'] },
  { points: [13, 14, 15, 16], bones: ['RingProximal', 'RingIntermediate', 'RingDistal'] },
  { points: [17, 18, 19, 20], bones: ['LittleProximal', 'LittleIntermediate', 'LittleDistal'] },
];

/** Turns bone b (whose segment runs from `from` to `to` now) towards `dir`. */
function aim(b, from, to, dir) {
  const current = to.clone().sub(from).normalize();
  const target = dir.clone().normalize();
  if (!Number.isFinite(target.x) || current.lengthSq() === 0) return;
  rotateWorld(b, new THREE.Quaternion().setFromUnitVectors(current, target));
}

/** Applies a world-space rotation to bone b, keeping its parent as it is. */
function rotateWorld(b, delta) {
  const world = b.getWorldQuaternion(new THREE.Quaternion());
  const parent = b.parent.getWorldQuaternion(new THREE.Quaternion());
  b.quaternion.copy(parent.invert().multiply(delta.multiply(world)));
  b.updateMatrixWorld(true);
}

function point(flat, i) {
  return new THREE.Vector3(flat[3 * i], -flat[3 * i + 1], flat[3 * i + 2]);
}

function poseArm(frame, side) {
  const S = side;
  const pose = frame.pose;
  const sh = point(pose, side === 'right' ? P.rightShoulder : P.leftShoulder);
  const el = point(pose, side === 'right' ? P.rightElbow : P.leftElbow);
  const raw = frame[side];
  const upper = bone(`${S}UpperArm`);
  const lower = bone(`${S}LowerArm`);
  const handBone = bone(`${S}Hand`);
  if (!raw) {
    // A hand out of the recording: its elbow and wrist points are guesses
    // at the edge of the video, so the arm hangs relaxed by the side
    // instead (the character's right arm is on the viewer's left).
    const out = side === 'right' ? -1 : 1;
    aim(upper, wp(upper), wp(lower), new THREE.Vector3(out * 0.16, -1, 0.02));
    aim(lower, wp(lower), wp(handBone), new THREE.Vector3(out * 0.06, -1, 0.16));
    const middle = bone(`${S}MiddleProximal`);
    aim(handBone, wp(handBone), wp(middle), new THREE.Vector3(out * 0.02, -1, 0.1));
    return;
  }
  const hand = Array.from({ length: 21 }, (_, i) => point(raw, i));
  const wr = hand[0];

  aim(upper, wp(upper), wp(lower), el.clone().sub(sh));
  aim(lower, wp(lower), wp(handBone), wr.clone().sub(el));

  // Hand: point it along wrist -> middle knuckle, then twist it so the
  // index knuckle is on the recorded side.
  const middle = bone(`${S}MiddleProximal`);
  const index = bone(`${S}IndexProximal`);
  const little = bone(`${S}LittleProximal`);
  const forward = hand[9].clone().sub(hand[0]);
  aim(handBone, wp(handBone), wp(middle), forward);
  const axis = wp(middle).sub(wp(handBone)).normalize();
  const flat = (v) => v.sub(axis.clone().multiplyScalar(v.dot(axis))).normalize();
  const nowAcross = flat(wp(index).sub(wp(little)));
  const wantAcross = flat(hand[5].clone().sub(hand[17]));
  if (Number.isFinite(nowAcross.x) && Number.isFinite(wantAcross.x)) {
    const angle = Math.atan2(
      nowAcross.clone().cross(wantAcross).dot(axis),
      nowAcross.dot(wantAcross),
    );
    rotateWorld(handBone, new THREE.Quaternion().setFromAxisAngle(axis, angle));
  }

  for (const { points, bones } of FINGERS) {
    const chain = bones.map((n) => bone(`${S}${n}`));
    if (chain.some((b) => !b)) continue;
    for (let k = 0; k < 3; k++) {
      const b = chain[k];
      const from = wp(b);
      // The distal bone has no humanoid child: it continues its parent.
      const to = k < 2 ? wp(chain[k + 1]) : from.clone().add(from.clone().sub(wp(chain[1])));
      aim(b, from, to, hand[points[k + 1]].clone().sub(hand[points[k]]));
    }
  }
}

function resetPose() {
  vrm.humanoid.resetNormalizedPose();
  vrm.scene.updateMatrixWorld(true);
}

function applyFrame(frame) {
  resetPose();
  // Head follows the recorded face a little: turn and tilt from the eyes.
  const le = point(frame.pose, P.leftEye);
  const re = point(frame.pose, P.rightEye);
  const roll = Math.atan2(le.y - re.y, le.x - re.x);
  const head = bone('head');
  if (head) head.rotation.z = THREE.MathUtils.clamp(roll, -0.25, 0.25) * 0.6;
  vrm.scene.updateMatrixWorld(true);
  poseArm(frame, 'right');
  poseArm(frame, 'left');
}

/** In-between frame on a Catmull-Rom curve through the recorded frames
 *  p0..p3 (t from p1 to p2): the speed changes smoothly at each recorded
 *  frame instead of in steps, which a straight blend would give. */
function curveFrame(p0, p1, p2, p3, t) {
  const t2 = t * t;
  const t3 = t2 * t;
  const mix = (a, b, c, d) => {
    if (!b || !c) return b ?? c;
    a = a ?? b;
    d = d ?? c;
    return b.map((v, i) => 0.5 * (2 * v + (-a[i] + c[i]) * t +
      (2 * a[i] - 5 * v + 4 * c[i] - d[i]) * t2 +
      (-a[i] + 3 * v - 3 * c[i] + d[i]) * t3));
  };
  return {
    pose: mix(p0.pose, p1.pose, p2.pose, p3.pose),
    right: mix(p0.right, p1.right, p2.right, p3.right),
    left: mix(p0.left, p1.left, p2.left, p3.left),
  };
}

function frameCamera(yaw) {
  vrm.scene.updateMatrixWorld(true);
  const head = wp(bone('head'));
  const hips = wp(bone('hips'));
  // Head to just below the waist, with room for both elbows at the sides.
  const top = head.y + 0.2;
  const bottom = hips.y - 0.02;
  const centre = new THREE.Vector3(head.x, (top + bottom) / 2, head.z);
  const span = (top - bottom) * 1.18;
  const distance = span / 2 / Math.tan(THREE.MathUtils.degToRad(camera.fov / 2));
  camera.position.set(
    centre.x + distance * Math.sin(yaw),
    centre.y,
    centre.z + distance * Math.cos(yaw),
  );
  camera.lookAt(centre);
}

window.setup = async (opts = {}) => {
  const loader = new GLTFLoader();
  loader.register((parser) => new VRMLoaderPlugin(parser));
  const gltf = await loader.loadAsync('/model.vrm');
  vrm = gltf.userData.vrm;
  VRMUtils.removeUnnecessaryVertices(gltf.scene);
  VRMUtils.combineSkeletons(gltf.scene);
  VRMUtils.rotateVRM0(vrm);
  vrm.scene.traverse((o) => { o.frustumCulled = false; });
  scene.add(vrm.scene);
  vrm.scene.updateMatrixWorld(true);
  // Face the camera (+Z): the character's left arm on the viewer's right.
  if (wp(bone('leftUpperArm')).x < wp(bone('rightUpperArm')).x) {
    vrm.scene.rotation.y += Math.PI;
    vrm.scene.updateMatrixWorld(true);
  }
  // Eyes on the viewer.
  vrm.scene.updateMatrixWorld(true);
  const eyes = wp(bone('head'));
  viewer.position.set(eyes.x, eyes.y, eyes.z + 2.5);
  if (vrm.lookAt) vrm.lookAt.target = viewer;
  if (vrm.expressionManager && opts.smile) {
    vrm.expressionManager.setValue('happy', opts.smile);
  }
  demos = await (await fetch('/demos.json')).json();
  return { signs: Object.keys(demos.signs), fps: demos.fps };
};

/** Each frame's values as one list per part, for the blends below. */
function mapFrame(f, fn) {
  return {
    pose: fn(f.pose, 'pose'),
    right: f.right ? fn(f.right, 'right') : null,
    left: f.left ? fn(f.left, 'left') : null,
  };
}

/** The way back from the last recorded pose to the first, so the clip
 *  loops without a seam: a cubic (Hermite) path that leaves the last pose
 *  at the speed the sign ended with and reaches the first pose at the speed
 *  the sign starts with. Its length grows with the distance to cover (in
 *  recorded frames, between 6 and 14). A hand must be in view, or out of
 *  view, at both ends; otherwise the arm would jump. */
function returnFrames(frames) {
  const n = frames.length;
  const last = frames[n - 1];
  const first = frames[0];
  for (const side of ['right', 'left']) {
    if (!last[side] !== !first[side]) {
      throw new Error(`the ${side} hand is in view at only one end of the sign`);
    }
  }
  // Speeds per recorded frame, averaged over two frames against noise.
  const speed = (a, b, part) => a[part] && b[part] ? a[part].map((v, i) => (v - b[part][i]) / 2) : null;
  const endSpeed = { pose: speed(last, frames[n - 3], 'pose'), right: speed(last, frames[n - 3], 'right'), left: speed(last, frames[n - 3], 'left') };
  const startSpeed = { pose: speed(frames[2], first, 'pose'), right: speed(frames[2], first, 'right'), left: speed(frames[2], first, 'left') };
  const wrist = (f) => f.right ? [f.right[0], f.right[1]] : [0, 0];
  const distance = Math.hypot(wrist(last)[0] - wrist(first)[0], wrist(last)[1] - wrist(first)[1]);
  const count = Math.max(6, Math.min(14, Math.round(distance * 24)));
  const out = [];
  for (let k = 1; k < count; k++) {
    const s = k / count;
    const s2 = s * s, s3 = s2 * s;
    const h00 = 2 * s3 - 3 * s2 + 1, h10 = s3 - 2 * s2 + s;
    const h01 = -2 * s3 + 3 * s2, h11 = s3 - s2;
    out.push(mapFrame(last, (values, part) => values.map((p0, i) =>
      h00 * p0 + h10 * count * endSpeed[part][i] +
      h01 * first[part][i] + h11 * count * startSpeed[part][i])));
  }
  return out;
}

/** Prepares one sign: frame count after doubling the frame rate. The clip
 *  is one closed loop: the recording, then the way back to its first pose,
 *  smoothed by a Catmull-Rom curve that wraps round, so its last frame
 *  leads straight into its first. */
window.startSign = (id, opts = {}) => {
  const recorded = demos.signs[id].frames;
  const frames = [...recorded, ...returnFrames(recorded)];
  const n = frames.length;
  const steps = opts.steps ?? 2;
  const out = [];
  for (let i = 0; i < n; i++) {
    const at = (k) => frames[(k + n) % n];
    for (let s = 0; s < steps; s++) {
      out.push(curveFrame(at(i - 1), at(i), at(i + 1), at(i + 2), s / steps));
    }
  }
  poseTarget = { frames: out, dt: 1 / (demos.fps * steps), yaw: opts.yaw ?? 0 };
  // Settle the hair and clothes physics on the first pose, then play the
  // loop through once unseen, so frame 0 continues the motion of the last
  // frame instead of starting from rest.
  applyFrame(out[0]);
  frameCamera(poseTarget.yaw);
  for (let i = 0; i < 90; i++) vrm.update(poseTarget.dt);
  for (const frame of out) {
    applyFrame(frame);
    vrm.update(poseTarget.dt);
  }
  return out.length;
};

/** Renders frame i of the prepared sign; returns a PNG data URL. */
window.renderFrame = (i) => {
  applyFrame(poseTarget.frames[i]);
  vrm.update(poseTarget.dt);
  renderer.render(scene, camera);
  return renderer.domElement.toDataURL('image/png');
};

/** Screen positions (pixels) of the resting arm's elbow and wrist after the
 *  last rendered frame, to check that arm holds still (render.mjs --probe). */
window.restArmOnScreen = (names = ['leftLowerArm', 'leftHand']) => {
  const out = {};
  for (const name of names) {
    const p = wp(bone(name)).project(camera);
    out[name] = [((p.x + 1) / 2) * SIZE * 2, ((1 - p.y) / 2) * SIZE * 2];
  }
  return out;
};
