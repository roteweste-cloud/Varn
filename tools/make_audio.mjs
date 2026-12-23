// Erzeugt alle Klaenge der Qualitaetsprobe rechnerisch (eigene Synthese, keine Fremdquellen).
import { writeFileSync } from "node:fs"; import { join } from "node:path";
const SR = 32000, OUT = join(import.meta.dirname, "..", "audio");
let seed = 7; const rnd = () => ((seed = (seed * 1103515245 + 12345) & 0x7fffffff) / 0x3fffffff) - 1;
const make = (name, dur, fn, gain = 0.8) => {
  const n = Math.floor(dur * SR), a = new Float64Array(n); fn(a, n);
  let m = 0; for (const v of a) m = Math.max(m, Math.abs(v)); const b = Buffer.alloc(44 + n * 2);
  b.write("RIFF", 0); b.writeUInt32LE(36 + n * 2, 4); b.write("WAVEfmt ", 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22);
  b.writeUInt32LE(SR, 24); b.writeUInt32LE(SR * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write("data", 36); b.writeUInt32LE(n * 2, 40);
  for (let i = 0; i < n; i++) b.writeInt16LE(Math.round(a[i] / (m || 1) * gain * 32767), 44 + i * 2);
  writeFileSync(join(OUT, name + ".wav"), b);
};
// Bandpass-Rauschen mit gleitender Frequenz
const noise = (a, t0, dur, f0, f1, q, env, g = 1) => { let l = 0, b = 0; const s = Math.floor(t0 * SR), n = Math.floor(dur * SR); for (let i = 0; i < n && s + i < a.length; i++) { const t = i / n, f = 2 * Math.sin(Math.PI * (f0 * (f1 / f0) ** t) / SR); const h = rnd() - l - q * b; b += f * h; l += f * b; a[s + i] += b * env(t) * g; } };
const tone = (a, t0, dur, f0, f1, dec, g = 1) => { let p = 0; const s = Math.floor(t0 * SR), n = Math.floor(dur * SR); for (let i = 0; i < n && s + i < a.length; i++) { const t = i / n; p += 2 * Math.PI * f0 * (f1 / f0) ** t / SR; a[s + i] += Math.sin(p) * Math.exp(-dec * t) * Math.min(1, i / 60) * g; } };
const bell = t => Math.sin(Math.PI * t) ** 2, hit = k => t => Math.exp(-k * t);
make("schwung", 0.22, a => noise(a, 0, 0.22, 700, 2600, 0.5, bell), 0.5);
make("schwung_schwer", 0.34, a => { noise(a, 0, 0.34, 300, 1500, 0.4, bell); tone(a, 0, 0.3, 120, 70, 3, 0.15); }, 0.6);
make("treffer", 0.24, a => { tone(a, 0, 0.18, 190, 60, 7); noise(a, 0, 0.12, 2400, 700, 0.7, hit(9), 0.8); });
make("treffer_schwer", 0.42, a => { tone(a, 0, 0.36, 140, 38, 5, 1.4); noise(a, 0, 0.2, 1800, 300, 0.6, hit(7), 1); noise(a, 0.03, 0.3, 400, 120, 0.4, hit(5), 0.5); }, 0.95);
make("wucht", 0.8, a => { tone(a, 0, 0.7, 85, 28, 4, 1.6); noise(a, 0, 0.6, 700, 90, 0.4, hit(5)); }, 0.95);
make("bruch", 0.6, a => { for (const [f, g] of [[1900, 1], [2870, .6], [4130, .4]]) tone(a, 0, 0.55, f, f * 0.985, 9, g * 0.5); noise(a, 0, 0.15, 5000, 1500, 0.5, hit(8)); }, 0.7);
make("schild", 0.7, a => { for (const [f, g] of [[310, 1], [742, .7], [1210, .5], [1893, .3]]) tone(a, 0, 0.65, f, f * 0.99, 6, g); }, 0.7);
make("glocke", 2.6, a => { for (const [f, g, d] of [[98, 1, 3], [196, .8, 4], [233, .7, 4.5], [294, .5, 5], [392, .5, 6], [523, .25, 8]]) tone(a, 0, 2.5, f, f * 0.998, d, g); noise(a, 0, 0.3, 900, 100, 0.4, hit(8), 0.8); }, 0.9);
make("netz", 0.5, a => { noise(a, 0, 0.3, 1500, 3800, 0.4, bell); noise(a, 0.25, 0.22, 900, 300, 0.5, hit(6)); }, 0.6);
make("sog", 2.8, a => { noise(a, 0, 2.8, 220, 520, 0.18, t => bell(t) * (0.7 + 0.3 * Math.sin(t * 40))); tone(a, 0, 2.8, 62, 80, 0.5, 0.2); }, 0.6);
make("rolle", 0.4, a => { noise(a, 0, 0.35, 380, 900, 0.6, bell); }, 0.45);
make("schritt", 0.14, a => { tone(a, 0, 0.07, 120, 60, 6, 0.7); noise(a, 0.0, 0.13, 900, 2200, 0.6, hit(7), 0.6); }, 0.5);
make("zerfall", 1.3, a => { noise(a, 0, 1.3, 2600, 500, 0.3, t => bell(t) * (0.5 + 0.5 * Math.abs(rnd()))); tone(a, 0, 1.0, 260, 90, 3, 0.15); }, 0.5);
make("ui_wahl", 0.16, a => { tone(a, 0, 0.14, 620, 620, 5); tone(a, 0.04, 0.12, 930, 930, 5, 0.6); }, 0.4);
make("ui_befehl", 0.18, a => { tone(a, 0, 0.16, 440, 660, 5); }, 0.4);
make("ui_zurueck", 0.16, a => tone(a, 0, 0.15, 500, 330, 5), 0.35);
make("ui_nein", 0.2, a => { tone(a, 0, 0.18, 170, 150, 4); tone(a, 0, 0.18, 181, 160, 4, 0.7); }, 0.4);
make("ui_pause", 0.9, a => { tone(a, 0, 0.85, 196, 195, 4); tone(a, 0, 0.85, 294, 293, 5, 0.5); }, 0.45);
// Nahtlose Atmosphaere: Tropfen, fernes Wasser, tiefer Unterton
make("ambiente", 16, (a, n) => {
  const w = new Float64Array(n + SR * 2); noise(w, 0, 18, 260, 300, 0.12, t => 0.55 + 0.45 * Math.sin(t * 18 * 0.7), 0.16);
  for (let i = 0; i < n; i++) { const k = Math.min(1, i / (SR * 2)); a[i] = w[i] * k + (i < SR * 2 ? w[n + i] * (1 - k) : 0); }
  for (const [f, g] of [[55, .05], [82.5, .03], [110.0625, .018]]) for (let i = 0; i < n; i++) a[i] += Math.sin(2 * Math.PI * Math.round(f * 16) / 16 * i / SR) * g * (0.7 + 0.3 * Math.sin(2 * Math.PI * i / n));
  for (let k = 0; k < 14; k++) { const t = 0.5 + k * 1.05 + rnd() * 0.3, f = 900 + Math.abs(rnd()) * 1300; tone(a, t, 0.12, f, f * 1.5, 7, 0.07); tone(a, t + 0.17, 0.1, f * 1.2, f * 1.7, 8, 0.03); }
}, 0.6);
// Hafenabend: Brandung in langen Zuegen, knarrendes Holz, ferne Boje
const naht = (a, n, w) => { for (let i = 0; i < n; i++) { const k = Math.min(1, i / (SR * 2)); a[i] += w[i] * k + (i < SR * 2 ? w[n + i] * (1 - k) : 0); } };
make("ambiente_kai", 20, (a, n) => {
  const w = new Float64Array(n + SR * 2); noise(w, 0, 22, 420, 460, 0.16, t => 0.25 + 0.75 * Math.sin(t * 22 * Math.PI / 5) ** 4, 0.2); noise(w, 0, 22, 160, 170, 0.2, t => 0.6 + 0.4 * Math.sin(t * 22 * Math.PI / 10), 0.12); naht(a, n, w);
  for (const [t, f] of [[2.4, 92], [7.9, 78], [13.1, 101], [17.2, 84]]) { noise(a, t, 0.5, f * 6, f * 9, 0.12, bell, 0.05); tone(a, t, 0.4, f, f * 1.25, 3, 0.02); }
  for (const t of [4.5, 14.5]) for (const [f, g] of [[587, .03], [1174, .012], [1570, .008]]) tone(a, t, 3.2, f, f * 0.999, 4, g);
}, 0.6);
// Watt: Wind in Wellen, glucksender Schlick, weit weg das Meer
make("ambiente_watt", 20, (a, n) => {
  const w = new Float64Array(n + SR * 2); noise(w, 0, 22, 520, 560, 0.09, t => 0.35 + 0.65 * Math.sin(t * 22 * Math.PI / 7) ** 2, 0.13); noise(w, 0, 22, 1150, 1200, 0.05, t => Math.sin(t * 22 * Math.PI / 10 + 1) ** 6, 0.05); noise(w, 0, 22, 110, 115, 0.2, t => 0.8, 0.12); naht(a, n, w);
  for (const [f, g] of [[49, .05], [73.5, .025]]) for (let i = 0; i < n; i++) a[i] += Math.sin(2 * Math.PI * Math.round(f * 20) / 20 * i / SR) * g;
  for (let k = 0; k < 9; k++) { const t = 0.9 + k * 2.05 + rnd() * 0.5, f = 170 + Math.abs(rnd()) * 150; tone(a, t, 0.13, f, f * 2.1, 5, 0.07); tone(a, t + 0.1, 0.09, f * 1.4, f * 2.6, 6, 0.04); }
}, 0.6);
// Klangring der Stimmgeberin: zwei fast gleiche Toene, die gegeneinander schweben
make("ton", 1.4, a => { for (const [f, g] of [[392, 1], [396, .9], [784, .35], [1181, .2]]) tone(a, 0, 1.35, f, f * 0.996, 3, g); noise(a, 0, 0.5, 600, 2400, 0.3, bell, 0.35); }, 0.55);
make("glocke_gross", 5.5, a => { for (const [f, g, d] of [[49, 1.2, 2.2], [98, 1, 2.6], [117, .8, 3], [147, .6, 3.4], [196, .5, 4], [262, .35, 5], [393, .25, 7]]) tone(a, 0, 5.4, f, f * 0.998, d, g); noise(a, 0, 0.6, 1400, 80, 0.35, hit(6), 1.1); }, 0.95);
make("flut", 4.0, a => { noise(a, 0, 4.0, 140, 420, 0.25, bell, 1.2); noise(a, 0.3, 3.4, 900, 2200, 0.12, bell, 0.5); tone(a, 0, 3.8, 38, 52, 0.4, 0.4); }, 0.8);
// Archiv: hohler Raum, einzelne Tropfen mit Nachhall, Papier
make("ambiente_archiv", 20, (a, n) => {
  const w = new Float64Array(n + SR * 2); noise(w, 0, 22, 190, 200, 0.14, t => 0.6 + 0.4 * Math.sin(t * 22 * Math.PI / 5), 0.13); noise(w, 0, 22, 2100, 2200, 0.04, t => Math.sin(t * 22 * Math.PI / 11) ** 8, 0.03); naht(a, n, w);
  for (const [f, g] of [[55, .04], [82.4, .03], [123.5, .012]]) for (let i = 0; i < n; i++) a[i] += Math.sin(2 * Math.PI * Math.round(f * 20) / 20 * i / SR) * g * (0.75 + 0.25 * Math.sin(2 * Math.PI * 2 * i / n));
  for (let k = 0; k < 11; k++) { const t = 0.6 + k * 1.65 + rnd() * 0.4, f = 1100 + Math.abs(rnd()) * 900; for (let e = 0; e < 4; e++) tone(a, t + e * 0.19, 0.16, f, f * 1.25, 6, 0.075 * 0.5 ** e); }
}, 0.6);
// Turm: Wind durch Fensterboegen, weit unten Brandung, ein stehender Glockenton
make("ambiente_turm", 20, (a, n) => {
  const w = new Float64Array(n + SR * 2); noise(w, 0, 22, 380, 420, 0.07, t => 0.4 + 0.6 * Math.sin(t * 22 * Math.PI / 5.5) ** 2, 0.12); noise(w, 0, 22, 820, 860, 0.03, t => Math.sin(t * 22 * Math.PI / 11 + 0.6) ** 4, 0.05); noise(w, 0, 22, 120, 125, 0.2, t => 0.7, 0.14); naht(a, n, w);
  for (const [f, g] of [[98, .03], [98.35, .03], [147, .012], [196, .01]]) for (let i = 0; i < n; i++) a[i] += Math.sin(2 * Math.PI * Math.round(f * 20) / 20 * i / SR) * g * (0.6 + 0.4 * Math.sin(2 * Math.PI * 3 * i / n));
}, 0.6);
console.log("Klaenge fertig");
