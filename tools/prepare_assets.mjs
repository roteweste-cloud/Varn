// Uebernimmt Modelle + Texturen aus art_raw nach art/ und schreibt Deck-taugliche Import-Einstellungen.
import { readFileSync, readdirSync, writeFileSync, mkdirSync, copyFileSync, existsSync } from "node:fs";
import { join, basename, dirname } from "node:path";
const ROOT = join(import.meta.dirname, ".."), RAW = join(ROOT, "art_raw"), ART = join(ROOT, "art");
const all = readdirSync(RAW, { recursive: true }).map(String).map(s => s.replaceAll("\\", "/"))
  .filter(f => !/Legacy|_zip|_godot|Origin at 0|Unity\/|FBX|OBJ|Unreal Normals|Normals-Unreal|Normals Unreal/.test(f.replace("(Godot-Unreal)", "").replace("Unreal-Godot", "")));
const find = n => all.find(f => basename(f) === n);
const sets = {
  anim: ["UAL1_Standard.glb", "UAL2_Standard.glb"],
  monsters: ["Imp.glb", "Puglin.glb"],
  chars: all.filter(f => /modular-character-outfits.*Modular Parts.*\.gltf$/.test(f) || /Rigged to Head Bone.*\.gltf$/.test(f) || /FullBody\.gltf$/.test(f)).map(f => basename(f)),
  props: all.filter(f => /^fantasy-props.*\.gltf$/.test(f)).map(f => basename(f)),
  village: all.filter(f => /^medieval-village.*\.gltf$/.test(f)).map(f => basename(f)),
};
const texImport = (normal, size) => `[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=false\ncompress/normal_map=${normal ? 1 : 2}\nmipmaps/generate=true\nprocess/size_limit=${size}\ndetect_3d/compress_to=0\n`;
const tdir = join(ART, "textures"); mkdirSync(tdir, { recursive: true });
let n = 0; const used = new Set();
const tex = (src, name, size) => { const d = join(tdir, name); if (used.has(name)) return; used.add(name); copyFileSync(src, d); if (!existsSync(d + ".import")) writeFileSync(d + ".import", texImport(/normal|nor_gl/i.test(name), size)); };
const clean = u => u.replace("_png.png", ".png").replace(/\.png\.png$/, ".png");
for (const [set, files] of Object.entries(sets)) {
  const out = join(ART, "models", set); mkdirSync(out, { recursive: true });
  for (const f of files) {
    const rel = find(f); if (!rel) { console.error("fehlt", f); process.exitCode = 1; continue; }
    const src = join(RAW, rel);
    if (f.endsWith(".glb")) { copyFileSync(src, join(out, f)); n++; continue; }
    const j = JSON.parse(readFileSync(src, "utf8"));
    for (const i of j.images ?? []) {
      const name = clean(decodeURIComponent(i.uri)), near = join(dirname(src), decodeURIComponent(i.uri));
      const s = existsSync(near) ? near : (find(name) && join(RAW, find(name)));
      if (s) tex(s, name, set === "chars" ? 1024 : 1024); else console.error("Textur fehlt", f, i.uri);
    }
    for (const b of j.buffers) copyFileSync(join(dirname(src), decodeURIComponent(b.uri)), join(out, basename(decodeURIComponent(b.uri))));
    // Materialien setzt das Spiel selbst ueber den Hauptshader, die Bildverweise entfallen.
    delete j.images; delete j.textures; delete j.samplers;
    for (const m of j.materials ?? []) { const c = m.pbrMetallicRoughness?.baseColorFactor; for (const k of Object.keys(m)) if (k !== "name") delete m[k]; if (c) m.pbrMetallicRoughness = { baseColorFactor: c }; }
    writeFileSync(join(out, f), JSON.stringify(j)); n++;
  }
}
for (const t of ["T_Imp_BaseColor_1", "T_Imp_BaseColor_2", "T_Imp_BaseColor_3", "T_Imp_Normal", "T_Imp_ORM", "T_Imp_Emissive", "T_Puglin_BaseColor_1", "T_Puglin_BaseColor_2", "T_Puglin_BaseColor_3", "T_Puglin_Normal", "T_Puglin_ORM", "T_Puglin_Emissive", "T_Ranger_2_BaseColor", "T_Ranger_3_BaseColor", "T_Peasant_2_BaseColor", "T_Peasant_3_BaseColor", "T_Superhero_Female_Light_BaseColor", "T_Superhero_Male_Ligh", "T_VineLeaf"]) {
  const s = find(t + ".png"); if (s) tex(join(RAW, s), t + ".png", 1024); else console.error("Textur fehlt", t);
}
for (const t of readdirSync(join(RAW, "polyhaven"))) for (const k of readdirSync(join(RAW, "polyhaven", t))) tex(join(RAW, "polyhaven", t, k), `ph_${t}_${k}`, 1024);
console.log(n, "Modelle,", used.size, "Texturen");
