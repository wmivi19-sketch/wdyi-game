import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

// Import only referenced resources, with an independent namespace per project.
const project = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const sources = [
  ['cabin', '../gold2/新建游戏项目', 'scenes/attic.tscn'],
  ['church', '../新建游戏项目', 'scenes/main.tscn'],
];
const textTypes = new Set(['.tscn', '.tres', '.gd', '.gdshader', '.svg']);
const manifestPath = path.join(project, 'docs', 'scene_sources.json');
const manifest = fs.existsSync(manifestPath) ? JSON.parse(fs.readFileSync(manifestPath, 'utf8')) : [];
for (const [name, relativeSource, entry] of sources) {
  const source = path.resolve(project, relativeSource);
  const target = path.join(project, 'worlds', name);
  if (fs.existsSync(path.join(target, entry)) && !process.argv.includes('--refresh')) {
    console.log(`Preserved existing ${name} scene and local edits.`);
    continue;
  }
  const pending = [entry];
  const visited = new Set();
  let bytes = 0;
  while (pending.length) {
    const resource = pending.pop();
    if (visited.has(resource)) continue;
    visited.add(resource);
    const original = path.resolve(source, resource);
    if (!original.startsWith(source + path.sep)) throw new Error(`Invalid resource: ${resource}`);
    const destination = path.join(target, resource);
    const data = fs.readFileSync(original);
    fs.mkdirSync(path.dirname(destination), { recursive: true });
    if (textTypes.has(path.extname(resource))) {
      let content = data.toString('utf8');
      for (const match of content.matchAll(/res:\/\/([^"\r\n\\]+)/g)) {
        pending.push(match[1]);
      }
      content = content.replaceAll('res://', `res://worlds/${name}/`);
      content = content.replace(/ uid="uid:\/\/[^" ]+"/g, '');
      if (name === 'church') content = content.replace(/^class_name SceneElement\r?\n/m, '');
      fs.writeFileSync(destination, content);
    } else {
      fs.copyFileSync(original, destination);
      // Preserve texture compression and mipmaps, while Godot assigns fresh UIDs.
      const sidecar = original + '.import';
      if (fs.existsSync(sidecar) && !fs.existsSync(destination + '.import')) {
        const settings = fs.readFileSync(sidecar, 'utf8');
        const params = settings.slice(settings.indexOf('[params]'));
        const importer = settings.match(/^importer="([^"]+)"/m)?.[1];
        if (importer) fs.writeFileSync(destination + '.import', `[remap]\nimporter="${importer}"\n\n${params}`);
      }
    }
    bytes += data.length;
  }
  const record = { name, source: relativeSource, entry: `res://worlds/${name}/${entry}`, files: visited.size, bytes };
  const index = manifest.findIndex(item => item.name === name);
  if (index < 0) manifest.push(record);
  else manifest[index] = record;
}
fs.writeFileSync(manifestPath, JSON.stringify(manifest, null, 2) + '\n');
console.log(JSON.stringify(manifest, null, 2));
