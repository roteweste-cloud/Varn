"""Kleinste Szene zum Pruefen der Technik: Boden, Haus, Saeule, Mauer"""
import bpy, math
from rechne import schirm
def stoff(n, f):
    m = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (*f, 1); b.inputs["Roughness"].default_value = 0.8; return m
def kiste(at, sz, m):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(at[0], -at[2], at[1])); o = bpy.context.object; o.scale = (sz[0], sz[2], sz[1]); o.data.materials.append(m)
def baue(s, roh):
    kiste((0, -0.5, 0), (40, 1, 40), stoff("b", (0.35, 0.3, 0.25))); kiste((-2, 2, -4), (6, 4, 3), stoff("h", (0.6, 0.5, 0.35))); kiste((3, 1.5, 0), (0.6, 3, 0.6), stoff("s", (0.3, 0.4, 0.5))); kiste((-1, 0.6, 3), (5, 1.2, 0.5), stoff("m", (0.4, 0.4, 0.4)))
    so = bpy.data.lights.new("Sonne", "SUN"); so.energy = 4; so.color = (1, 0.72, 0.45); so.angle = 0.02; o = bpy.data.objects.new("Sonne", so); s.collection.objects.link(o); o.rotation_euler = (math.radians(55), 0, math.radians(-60)); o.lightgroup = "haupt"
    w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (0.25, 0.35, 0.6, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 0.6; w.lightgroup = "grund"
    l = bpy.data.lights.new("Lampe", "POINT"); l.energy = 150; l.color = (1, 0.6, 0.3); o = bpy.data.objects.new("Lampe", l); s.collection.objects.link(o); o.location = (4, 1, 2.5); o.lightgroup = "schalt"
    return [-9, -6, 9, 7]
