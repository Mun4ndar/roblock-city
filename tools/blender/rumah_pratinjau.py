# Pratinjau cepat kit rumah (exec setelah helpers.py dan rumah_kit.py): show("j") lalu look(mode=angles).
COL = {"ShellWall": (0.93, 0.85, 0.65), "ShellRoof": (0.45, 0.2, 0.15), "ShellTrim": (0.95, 0.95, 0.93),
       "ShellGlass": (0.4, 0.6, 0.8), "ShellDoor": (0.4, 0.25, 0.12), "ShellStone": (0.5, 0.5, 0.5),
       "ShellWood": (0.55, 0.38, 0.2), "ShellAccent": (0.8, 0.2, 0.3), "ShellBrick": (0.6, 0.25, 0.18),
       "ShellLeaf": (0.15, 0.5, 0.15), "ShellRef": (1, 0, 1)}


def show(key):
    base = bpy.data.scenes["Scene"]
    bpy.context.window.scene = base
    bangun(key)
    sc = SC
    for name, b in BM.items():
        bmesh.ops.recalc_face_normals(b, faces=b.faces[:])
        me = bpy.data.meshes.new(sc.name + "_" + name)
        b.to_mesh(me)
        ob = bpy.data.objects.new(name, me)
        mat = bpy.data.materials.new(name + "_" + key)
        c = COL.get(name, (0.5, 0.5, 0.5)) + (1,)
        mat.diffuse_color = c
        mat.use_nodes = True
        bs = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        bs.inputs["Base Color"].default_value = c
        me.materials.append(mat)
        sc.collection.objects.link(ob)
    bpy.context.window.scene = sc
    return {o.name: len(o.data.polygons) for o in sc.objects if o.type == "MESH"}
