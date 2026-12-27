import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const file = (name) => readFile(new URL('../' + name, import.meta.url));
const pieces = [
  ['rolling_stock/wagon', 11, 3396],
  ['rolling_stock/battery', 5, 524],
  ['rolling_stock/reel', 5, 928],
  ['architecture/shed', 12, 1304],
  ['architecture/balloon', 9, 3280],
];

test('the Red Switch studio and its five self-contained models are portable', async () => {
  const clean = (bytes) => {
    const raw = bytes.toString('latin1').replaceAll('\0', '').replaceAll('\\', '/');
    assert.doesNotMatch(raw, /(?:[a-z]:)?\/?(?:users|home)\/[a-z0-9._-]+\//i);
    assert.doesNotMatch(raw, /[a-z]:\/(?:documents and settings|onedrive|desktop|temp)\//i);
  };
  const studio = await file('art/railcar/RedSwitch.blend');
  assert.equal(studio.subarray(0, 7).toString('ascii'), 'BLENDER');
  clean(studio);
  let faces = 0;
  let meshes = 0;
  for (const [name, groups, triangles] of pieces) {
    const bytes = await file('Game/' + name + '.glb');
    clean(bytes);
    assert.equal(bytes.toString('ascii', 0, 4), 'glTF');
    assert.equal(bytes.readUInt32LE(4), 2);
    assert.equal(bytes.readUInt32LE(8), bytes.length);
    assert.equal(bytes.toString('ascii', 16, 20), 'JSON');
    const doc = JSON.parse(bytes.toString('utf8', 20, 20 + bytes.readUInt32LE(12)));
    assert.equal(doc.asset.copyright, 'Snowline 47');
    assert.equal(doc.scenes.length, 1);
    assert.equal(doc.meshes.length, groups);
    assert.ok([...doc.buffers, ...(doc.images || [])].every((item) => !item.uri));
    const count = doc.meshes
      .flatMap((mesh) => mesh.primitives)
      .reduce((n, p) => {
        assert.equal(p.mode ?? 4, 4);
        assert.ok(doc.materials[p.material]);
        assert.ok(doc.accessors[p.attributes.NORMAL]);
        return n + doc.accessors[p.indices].count;
      }, 0);
    assert.equal(count, triangles * 3);
    faces += count / 3;
    meshes += doc.meshes.length;
  }
  assert.equal(faces, 9432);
  assert.equal(meshes, 42);
});

test('release metadata, Windows and guide agree', async () => {
  const { version } = JSON.parse(await file('package.json'));
  const lock = JSON.parse(await file('package-lock.json'));
  assert.equal(lock.version, version);
  assert.equal(lock.packages[''].version, version);
  assert.ok((await file('Game/project.godot')).includes('config/version="' + version + '"'));
  assert.ok((await file('Game/export_presets.cfg')).includes('application/product_version="' + version + '.0"'));
  assert.ok((await file('docs/START.txt')).includes(version));
});
