import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const sdkRoot = path.resolve(__dirname, '..', '..');

const registry = JSON.parse(fs.readFileSync(path.join(sdkRoot, 'plugins', 'registry.json'), 'utf8'));
assert.equal(registry.schema_version, '1.0.0');
assert.ok(Array.isArray(registry.plugins) && registry.plugins.length >= 5);

const seen = new Set<string>();
for (const entry of registry.plugins) {
  assert.ok(!seen.has(entry.id), `Duplicate id: ${entry.id}`);
  seen.add(entry.id);
  const manifestPath = path.join(sdkRoot, 'plugins', entry.manifest_path);
  assert.ok(fs.existsSync(manifestPath), `Missing manifest: ${entry.manifest_path}`);
  const manifest = JSON.parse(fs.readFileSync(manifestPath, 'utf8'));
  assert.equal(manifest.id, entry.id);
  assert.equal(manifest.type, entry.type);
  assert.equal(manifest.version, entry.version);
}

console.log(`TypeScript SDK Conformance: verified ${registry.plugins.length} registry entries and plugin manifests.`);
