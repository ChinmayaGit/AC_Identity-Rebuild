#!/usr/bin/env python3
"""Extracts the map data the mission builder needs from the game's asset cache
and embeds it in mission_builder.html.

For every playable scene it reads, from the scene's asset bundle:
  * the minimap texture and its world bounds (the UIMapData component's
    m_startPos / m_endPos, the same values the game's minimap uses), and
  * the NavMeshData: the surface the game's characters walk on. It is
    rasterised to a 1 m grid holding the lowest and highest walkable height
    of each cell. A cell with two heights at least 2 m apart has a floor under
    a roof: an arcade, a covered passage or a room.

Usage (needs: pip install UnityPy numpy Pillow):
  python3 build_map_data.py <GameData_Cache dir> [mission_builder.html]

The cache is the folder of UUID-named files from GameData_Cache.zip.
"""
import base64
import glob
import io
import json
import math
import os
import re
import struct
import sys
import zlib

import numpy as np
import UnityPy
from PIL import Image

# Scene name -> region. The first scene listed for a region supplies its map
# picture (the layouts of a region's scenes match).
SCENES = {
    'MonteRiggioni_DayTime': 'Monteriggioni',
    'MonteRiggioni_NightTime': 'Monteriggioni',
    'Firenze_palazzo_daytime': 'Firenze_Palazzo',
    'Firenze_palazzo_nighttime': 'Firenze_Palazzo',
    'Firenze_santacroce_sunny': 'Firenze_SantaCroce',
    'Firenze_santacroce_stormy': 'Firenze_SantaCroce',
    'Firenze_santacroce_Tutorial': 'Firenze_SantaCroce',
    'Roma_Coloseum_Afternoon': 'Roma_Coloseum',
    'Roma_Coloseum_Foggy': 'Roma_Coloseum',
    'Roma_Castello_SantAngelo_Overcast': 'Roma_SanAngelo',
    'Roma_Castello_SantAngelo_stormy': 'Roma_SanAngelo',
    'Forli_dusk': 'Forli',
    'Forli_siege': 'Forli',
}
MAP_PX = 512      # map picture size
MAP_SHADES = 12   # grey levels kept in the picture


def rasterise(nav, x0, z0, x1, z1):
    """Lowest and highest navmesh height per 1 m cell (inf / -inf if none)."""
    w, h = int(math.ceil(x1 - x0)), int(math.ceil(z1 - z0))
    lo = np.full((h, w), np.inf)
    hi = np.full((h, w), -np.inf)
    for tile in nav['m_NavMeshTiles']:
        d = bytes(tile['m_MeshData'])
        if len(d) < 72:
            continue
        # Detour tile, version 16: 11 ints, bmin, bmax, quant factor = 72 bytes.
        header = struct.unpack_from('<11i', d, 0)
        poly_count, vert_count = header[5], header[6]
        verts = np.array(struct.unpack_from(f'<{vert_count * 3}f', d, 72)).reshape(-1, 3)
        off = 72 + vert_count * 12
        for i in range(poly_count):
            # Poly, 32 bytes: verts[6] u16, neis[6] u16, flags u32,
            # vertCount u8, area/type u8, padding.
            p = off + i * 32
            n = d[p + 28]
            if d[p + 29] >> 6:  # off-mesh connection, not a surface
                continue
            idx = struct.unpack_from('<6H', d, p)[:n]
            for k in range(1, n - 1):
                a, b, c = verts[idx[0]], verts[idx[k]], verts[idx[k + 1]]
                den = (b[2] - c[2]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[2] - c[2])
                if abs(den) < 1e-9:
                    continue
                mnx = max(0, int(math.floor(min(a[0], b[0], c[0]) - x0)))
                mxx = min(w - 1, int(math.ceil(max(a[0], b[0], c[0]) - x0)))
                mnz = max(0, int(math.floor(min(a[2], b[2], c[2]) - z0)))
                mxz = min(h - 1, int(math.ceil(max(a[2], b[2], c[2]) - z0)))
                if mxx < mnx or mxz < mnz:
                    continue
                gx, gz = np.meshgrid(np.arange(mnx, mxx + 1), np.arange(mnz, mxz + 1))
                px, pz = x0 + gx + 0.5, z0 + gz + 0.5
                w1 = ((b[2] - c[2]) * (px - c[0]) + (c[0] - b[0]) * (pz - c[2])) / den
                w2 = ((c[2] - a[2]) * (px - c[0]) + (a[0] - c[0]) * (pz - c[2])) / den
                w3 = 1 - w1 - w2
                inside = (w1 >= -0.02) & (w2 >= -0.02) & (w3 >= -0.02)
                if not inside.any():
                    continue
                y = w1 * a[1] + w2 * b[1] + w3 * c[1]
                cells = (slice(mnz, mxz + 1), slice(mnx, mxx + 1))
                lo[cells] = np.where(inside, np.minimum(lo[cells], y), lo[cells])
                hi[cells] = np.where(inside, np.maximum(hi[cells], y), hi[cells])
    return w, h, lo, hi


def encode_heights(a, walk, base, step):
    """uint8 per cell: (height - base) / step, 255 = nobody can stand here."""
    q = np.full(a.shape, 255, np.uint8)
    q[walk] = np.clip(np.round((a[walk] - base) / step), 0, 254).astype(np.uint8)
    return base64.b64encode(zlib.compress(q.tobytes(), 9)).decode()


def read_scene(path):
    try:
        env = UnityPy.load(path)
    except Exception:
        return None
    scene = None
    for o in env.objects:
        if o.type.name == 'AssetBundle':
            for c in o.read_typetree().get('m_Container', []):
                name = os.path.basename(c[0]).replace('.unity', '')
                if name in SCENES:
                    scene = name
    if not scene:
        return None
    nav = map_data = None
    textures = {}
    for o in env.objects:
        if o.type.name == 'NavMeshData':
            nav = o.read_typetree()
        elif o.type.name == 'Texture2D':
            try:
                t = o.read()
                if 'minimap' in t.m_Name.lower():
                    textures[o.path_id] = t
            except Exception:
                pass
        elif o.type.name == 'MonoBehaviour':
            try:
                t = o.read_typetree()
                if 'm_startPos' in t:
                    map_data = t
            except Exception:
                pass
    if not (nav and map_data):
        return None
    return scene, nav, map_data, textures.get(map_data['m_miniMap']['m_PathID'])


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    cache = sys.argv[1]
    html = sys.argv[2] if len(sys.argv) > 2 else os.path.join(
        os.path.dirname(os.path.abspath(__file__)), '..', 'mission_builder.html')

    scenes, maps = {}, {}
    for path in sorted(glob.glob(os.path.join(cache, '*'))):
        found = read_scene(path)
        if not found or found[0] in scenes:
            continue
        scene, nav, md, texture = found
        region = SCENES[scene]
        x0, z0 = md['m_startPos']['x'], md['m_startPos']['y']
        x1, z1 = md['m_endPos']['x'], md['m_endPos']['y']
        w, h, lo, hi = rasterise(nav, x0, z0, x1, z1)
        walk = np.isfinite(lo)
        base = math.floor(lo[walk].min())
        step = 0.25 if hi[walk].max() - base <= 63.5 else 0.5
        scenes[scene] = {
            'region': region,
            'b': [round(v, 2) for v in (x0, z0, x1, z1)],
            'w': w, 'h': h, 'base': base, 'step': step,
            'lo': encode_heights(lo, walk, base, step),
            'hi': encode_heights(hi, walk, base, step),
        }
        first_scene = next(s for s, r in SCENES.items() if r == region)
        if texture is not None and (region not in maps or scene == first_scene):
            # The game draws the map in the alpha channel.
            img = texture.image.split()[-1].resize((MAP_PX, MAP_PX), Image.LANCZOS)
            img = img.quantize(colors=MAP_SHADES, method=Image.Quantize.MEDIANCUT)
            buf = io.BytesIO()
            img.save(buf, 'PNG', optimize=True)
            maps[region] = {
                'b': [round(v, 2) for v in (x0, z0, x1, z1)],
                'img': 'data:image/png;base64,' + base64.b64encode(buf.getvalue()).decode(),
            }
        cover = int((((hi - lo) >= 2.0) & walk).sum())
        print(f'{scene}: {w}x{h} m, {int(walk.sum())} walkable cells, {cover} covered')

    missing = set(SCENES) - set(scenes)
    if missing:
        print('warning: scenes not found in the cache:', ', '.join(sorted(missing)))
    data = json.dumps({'maps': maps, 'scenes': scenes}, separators=(',', ':'))
    page = open(html, encoding='utf-8').read()
    start = '<script id="mapdata" type="application/json">'
    if start not in page:
        sys.exit(f'{html} has no {start} block')
    page = re.sub(re.escape(start) + r'.*?</script>', lambda _: start + data + '</script>',
                  page, count=1, flags=re.S)
    open(html, 'w', encoding='utf-8').write(page)
    print(f'wrote {len(data) // 1024} KB of map data into {html}')


if __name__ == '__main__':
    main()
