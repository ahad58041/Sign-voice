// Downloads the pinned three.js and three-vrm files that render.html uses
// into tools/avatar/vendor/ (git-ignored). Both libraries are MIT licensed.
//
//   node tools/avatar/fetch-vendor.mjs

import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const vendor = join(dirname(fileURLToPath(import.meta.url)), 'vendor');
const THREE = 'https://cdn.jsdelivr.net/npm/three@0.186.1/';
const VRM = 'https://cdn.jsdelivr.net/npm/@pixiv/three-vrm@3.5.5/';

const files = [
  [THREE, 'build/three.module.js', 'three'],
  [THREE, 'build/three.core.js', 'three'],
  [THREE, 'examples/jsm/loaders/GLTFLoader.js', 'three'],
  [THREE, 'examples/jsm/utils/BufferGeometryUtils.js', 'three'],
  [THREE, 'examples/jsm/utils/SkeletonUtils.js', 'three'],
  [THREE, 'LICENSE', 'three'],
  [VRM, 'lib/three-vrm.module.js', 'three-vrm'],
  [VRM, 'LICENSE', 'three-vrm'],
];

for (const [base, path, folder] of files) {
  const res = await fetch(base + path);
  if (!res.ok) throw new Error(`${base}${path}: ${res.status}`);
  const target = join(vendor, folder, path);
  mkdirSync(dirname(target), { recursive: true });
  writeFileSync(target, Buffer.from(await res.arrayBuffer()));
  console.log(folder, path);
}
