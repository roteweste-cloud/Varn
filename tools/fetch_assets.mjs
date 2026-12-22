// Laedt die freigegebenen Gratis-Pakete (CC0) von itch.io und Texturen von Poly Haven nach art_raw/.
import { mkdir, writeFile, stat } from "node:fs/promises";
import { join } from "node:path";
const RAW = join(import.meta.dirname, "..", "art_raw");
const PACKS = ["universal-animation-library", "universal-animation-library-2", "universal-base-characters",
  "modular-character-outfits-fantasy", "medieval-village-megakit", "fantasy-props-megakit", "bestiary-dungeon-monsters-kit"];
const TEXTURES = ["castle_wall_slates", "broken_wall", "cobblestone_floor_08", "rock_wall_10", "wood_planks_grey"];
const exists = async p => !!(await stat(p).catch(() => null));

async function pack(slug) {
  const out = join(RAW, "_zip", slug + ".zip");
  if (await exists(out)) return console.log("vorhanden", slug);
  const base = `https://quaternius.itch.io/${slug}`;
  const jar = new Map();
  const req = async (url, opt = {}) => {
    const r = await fetch(url, { ...opt, headers: { ...(opt.headers || {}), cookie: [...jar].map(([k, v]) => `${k}=${v}`).join("; ") } });
    for (const c of r.headers.getSetCookie()) { const [kv] = c.split(";"); const i = kv.indexOf("="); jar.set(kv.slice(0, i), kv.slice(i + 1)); }
    return r;
  };
  const token = h => h.match(/name="csrf_token" value="([^"]+)"/)?.[1] ?? h.match(/value="([^"]+)" name="csrf_token"/)?.[1];
  const csrf = token(await (await req(base)).text());
  const form = body => ({ method: "POST", body: new URLSearchParams(body) });
  const dl = await (await req(`${base}/download_url`, form({ csrf_token: csrf }))).json();
  if (!dl.url) throw new Error(`${slug}: keine Downloadseite ${JSON.stringify(dl)}`);
  const page = await (await req(dl.url)).text();
  const ids = [...page.matchAll(/data-upload_id="(\d+)"[\s\S]*?class="name"[^>]*title="([^"]+)"|title="([^"]+)" class="name"/g)].map(m => [m[1], m[2] ?? m[3]]);
  const std = ids.find(([id, n]) => id && /Standard/.test(n));
  if (!std) throw new Error(`${slug}: Standard nicht gefunden ${JSON.stringify(ids)}`);
  const f = await (await req(`${base}/file/${std[0]}?source=game_download`, form({ csrf_token: token(page) ?? csrf }))).json();
  if (!f.url) throw new Error(`${slug}: keine Datei-URL ${JSON.stringify(f)}`);
  const buf = Buffer.from(await (await fetch(f.url)).arrayBuffer());
  if (buf.readUInt32LE(0) !== 0x04034b50) throw new Error(`${slug}: kein ZIP`);
  await writeFile(out, buf);
  console.log("ok", std[1], (buf.length / 1e6).toFixed(1), "MB");
}
async function tex(name) {
  const j = await (await fetch(`https://api.polyhaven.com/files/${name}`)).json();
  const dir = join(RAW, "polyhaven", name); await mkdir(dir, { recursive: true });
  for (const k of ["Diffuse", "nor_gl", "arm"]) {
    const buf = Buffer.from(await (await fetch(j[k]["1k"].jpg.url)).arrayBuffer());
    await writeFile(join(dir, k.toLowerCase() + ".jpg"), buf);
  }
  console.log("ok Textur", name);
}
await mkdir(join(RAW, "_zip"), { recursive: true });
let bad = 0;
for (const [fn, list] of [[pack, PACKS], [tex, TEXTURES]])
  for (const n of list) await fn(n).catch(e => { bad++; console.error("FEHLER", e.message); });
process.exit(bad ? 1 : 0);
