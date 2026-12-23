"""Packt einen Windows-Export als ZIP mit einem Ordner Varn. Aufruf: packe_windows.py <Ordner> <Ziel.zip>"""
import os, sys, zipfile
quelle, ziel = sys.argv[1:3]
DATEIEN = ["Varn.exe", "Varn.pck", "ANLEITUNG.md", "LIZENZEN.md", "GODOT-LIZENZEN.txt", "SCHRIFT-LIZENZEN.txt"]
with zipfile.ZipFile(ziel, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for d in DATEIEN: z.write(os.path.join(quelle, d), "Varn/" + d)
print("Archiv: %s %d MB" % (os.path.basename(ziel), os.path.getsize(ziel) >> 20))
