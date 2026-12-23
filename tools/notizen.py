"""Gibt den Text fuer die Veroeffentlichung aus: oberster Abschnitt aus CHANGELOG.md plus Hinweise zum Herunterladen."""
import re, sys
sys.stdout.reconfigure(encoding="utf-8", newline="\n")
version = re.search(r'config/version="(.+?)"', open("project.godot", encoding="utf-8").read())[1]
neu = open("CHANGELOG.md", encoding="utf-8").read().split("\n## ")[1].strip()
if not neu.startswith(version + " "): sys.exit("CHANGELOG.md beginnt nicht mit Version " + version)
print("## " + neu + """

## Herunterladen
| Gerät | Paket |
|---|---|
| Windows mit Snapdragon (ARM64) | `Varn-Windows-ARM64.zip` |
| Windows mit Intel oder AMD | `Varn-Windows-x64.zip` |
| Steam Deck | `Varn-SteamDeck.tar.gz` |

**Ab 1.1.0** aktualisiert sich das Spiel im Titelbild selbst. Wer noch 1.0.0 hat, lädt dieses Paket einmal von Hand und ersetzt den alten Ordner. Spielstände bleiben erhalten.

**Windows:** ZIP mit Rechtsklick → „Alle extrahieren“ entpacken und `Varn.exe` starten. Das Spiel ist nicht signiert, Windows kann beim ersten Start warnen: „Weitere Informationen“ → „Trotzdem ausführen“.

**Noch nicht geprüft:** Auf einem echten Steam Deck und auf einem echten Intel/AMD-Rechner wurde das Spiel noch nicht getestet, auch das Update dort nicht. Rückmeldungen gern als Issue.

Steuerung und Tipps stehen in der [Anleitung](https://github.com/roteweste-cloud/Varn/blob/main/ANLEITUNG.md).""")
