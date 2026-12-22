// Vergleicht Skelette, Animationen und Materialien der Rohpakete.
import { readFileSync, readdirSync, writeFileSync } from "node:fs";
import { join, basename } from "node:path";
const RAW = join(import.meta.dirname, "..", "art_raw");
const files = readdirSync(RAW, { recursive: true }).map(String).filter(f => /\.(glb|gltf)$/i.test(f) && !/Legacy/.test(f));
const load = f => { const b = readFileSync(join(RAW, f)); return /\.glb$/i.test(f) ? JSON.parse(b.subarray(20, 20 + b.readUInt32LE(12)).toString()) : JSON.parse(b.toString()); };
const report = {}; let ref;
for (const f of files) {
  const j = load(f), skin = j.skins?.[0];
  const tris = (j.meshes ?? []).flatMap(m => m.primitives).reduce((s, p) => s + (p.indices != null ? j.accessors[p.indices].count / 3 : 0), 0);
  const bones = skin ? skin.joints.map(i => j.nodes[i].name) : [];
  const parent = {}; (j.nodes ?? []).forEach(n => (n.children ?? []).forEach(c => parent[j.nodes[c].name] = n.name));
  const anims = (j.animations ?? []).map(a => [a.name, +Math.max(...a.samplers.map(s => j.accessors[s.input].max[0])).toFixed(2)]);
  if (!ref && anims.length && /universal-animation-library[\\/]/.test(f)) ref = new Set(bones);
  report[f] = { tris, bones, parent: bones.map(b => parent[b] ?? null), anims, mats: (j.materials ?? []).map(m => m.name) };
}
writeFileSync(join(RAW, "_report.json"), JSON.stringify(report));
for (const [f, r] of Object.entries(report)) if (r.bones.length) {
  const miss = r.bones.filter(b => !ref.has(b)), lack = [...ref].filter(b => !r.bones.includes(b));
  console.log(`${f.split(/[\\/]/)[0].slice(0, 26)} | ${basename(f)} | ${r.tris} Dreiecke | ${r.bones.length} Knochen | fremd ${miss.length} ${miss.slice(0, 4)} | fehlt ${lack.length} | ${r.anims.length} Anim.`);
}
for (const [f, r] of Object.entries(report)) if (r.anims.length) console.log(`\n## ${basename(f)}\n` + r.anims.map(a => a.join(" ")).join(", "));
