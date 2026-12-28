
# ---- a look at what was made (STAGE names a kind of part)
def sheet(kinds, path, focus, size, yaws=(0, 2.6)):
    objs = [o for o in scene.objects if o.type == 'MESH']; pick = [o for o in objs if any(o.name.startswith(k) for k in kinds)]
    scene.render.engine = 'BLENDER_WORKBENCH'; sh = scene.display.shading; sh.light = 'STUDIO'; sh.color_type = 'MATERIAL'; sh.show_cavity = True; scene.render.resolution_x = scene.render.resolution_y = 360
    pal = {'main': '2f7fb0', 'second': 'f2efe6', 'trim': 'e0574f', 'rib': '24648c', 'legs': '3b4660', 'legs2': '2a3348', 'stripe': 'e0574f', 'button': 'ffffff', 'belt': '5a3420', 'gold': 'f0b93a', 'glove': 'ffffff', 'glove2': '2f7fb0', 'sock': 'ffffff', 'shoe': 'f0eee8', 'shoe2': 'e0574f', 'sole': 'bbbbbb', 'hair': '6b3a1e', 'hat': '2f5d43', 'hat2': 'f2efe6', 'glass': '223344', 'frame': '222222', 'metal': 'aab0b8', 'horn': 'efe4c8', 'green': '6fae4a', 'pale': 'cfe0a0', 'white': 'ffffff', 'black': '1a1a1a', 'orange': 'ee6a20', 'yellow': 'f2c832', 'red': 'd8402f', 'blue': '3a6fc0', 'brown': '6a4a28', 'pink': 'f0a0a0', 'ball': 'ffffff', 'cream': 'f6ecc0', 'dark': '33502a', 'tie': 'e0574f', 'lens': 'bcd8e8', 'shade': '15181c'}
    for n, m in MATS.items(): m.diffuse_color = srgb(pal.get(n, 'd9a07c'))
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); scene.collection.objects.link(cam); scene.camera = cam; cam.data.type = 'ORTHO'; cam.data.ortho_scale = size; files = []
    import numpy as np
    tiles = []
    for p in pick:
        for yaw in yaws:
            for o in objs: o.hide_render = not (o is p or o in (body, eyes, brows))
            d = Vector((math.sin(yaw), -math.cos(yaw), .12)); cam.location = Vector(focus) + d * 4; cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
            scene.render.filepath = path + '.tmp.png'; bpy.ops.render.render(write_still=True); im = bpy.data.images.load(path + '.tmp.png'); a = np.array(im.pixels[:]).reshape(360, 360, 4); bpy.data.images.remove(im); tiles.append(a)
    cols = 6; rows = -(-len(tiles) // cols); big = np.ones((rows * 360, cols * 360, 4))
    for i, t in enumerate(tiles): r, c = divmod(i, cols); big[(rows - 1 - r) * 360:(rows - r) * 360, c * 360:(c + 1) * 360] = t
    im = bpy.data.images.new('s', cols * 360, rows * 360); im.pixels = big.ravel(); im.filepath_raw = path; im.file_format = 'PNG'; im.save(); print('SHEET', path, [p.name for p in pick])
print('BUILT', WHO, {o.name: len(o.data.vertices) for o in scene.objects if o.type == 'MESH'})
VIEWS = {'tops': (['top_'], (0, 0, 1.2), 1.7), 'legs': (['legs_', 'belt', 'socks'], (0, 0, .58), 1.25), 'feet': (['shoes_'], (0, 0, .14), .55), 'hands': (['glove_', 'band_'], (.0, 0, 1.40), 2.0), 'hair': (['hair_', 'beard_', 'glasses'], (0, 0, J['Head'].z + .08), .62), 'hats': (['hat_'], (0, 0, J['Head'].z + .13), .72), 'costumes': (['costume_'], (0, 0, 1.1), 2.4)}
for n in STAGE.split(','):
    if n in VIEWS: sheet(VIEWS[n][0], '%s/w_%s_%s.png' % (OUT, WHO, n), VIEWS[n][1], VIEWS[n][2])