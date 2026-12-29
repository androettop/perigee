#!/usr/bin/env python3
"""Thumbnails for .3mf files: the preview inside the file or, without one, a render of the model in its colors.
  thumbnails-3mf.py input.3mf output.png size
  thumbnails-3mf.py --install    registers it for the file managers of this user"""
import sys, re, json, zipfile
import xml.etree.ElementTree as ET
from PIL import Image, ImageDraw

MAX_MODEL = 600_000_000  # bytes of XML, uncompressed
PREVIEWS = [r'Auxiliaries/\.thumbnails/thumbnail_middle\.png', r'Metadata/plate_1\.png',
            r'Auxiliaries/\.thumbnails/thumbnail_3mf\.png', r'Metadata/thumbnail\.(png|jpe?g)',
            r'Metadata/plate_\d+\.png', r'.*thumbnail[^/]*\.(png|jpe?g)']


def embedded(z):
    names = z.namelist()
    for pat in PREVIEWS:
        for n in names:
            if re.fullmatch(pat, n, re.I) and z.getinfo(n).file_size < 50_000_000:
                try:
                    im = Image.open(z.open(n)).convert('RGBA')
                except Exception:
                    continue
                box = im.getchannel('A').getbbox()
                if box:
                    return im.crop(box)


def finish(im, size):
    """Fits it. A dark picture without a background gets a light one, or it would not be seen."""
    solid = im.getchannel('A').getextrema()[0] > 128
    pad = 0 if solid else max(2, size // 24)
    s = min((size - 2 * pad) / im.width, (size - 2 * pad) / im.height)
    im = im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS)
    if solid:
        return im
    out = Image.new('RGBA', (size, size))
    a = im.getchannel('A').point(lambda v: 255 if v > 128 else 0)
    h = im.convert('L').histogram(a)
    if sum(h[:70]) > 0.45 * max(1, sum(h)):
        ImageDraw.Draw(out).rounded_rectangle((0, 0, size - 1, size - 1), size // 12, (205, 205, 205, 255))
    out.alpha_composite(im, ((size - im.width) // 2, (size - im.height) // 2))
    return out


def rgb(c):
    m = re.match(r'#?([0-9a-fA-F]{6})', c or '')
    return tuple(int(m[1][i:i + 2], 16) for i in (0, 2, 4)) if m else (190, 190, 190)


def painted(code):
    """Main filament of a paint_color, which is a tree of subdivisions (Bambu Studio, Orca)."""
    it = iter(int(c, 16) for c in reversed(code))
    w = {}

    def walk(weight):
        v = next(it)
        if v & 3:
            k = (v & 3) + 1
            for _ in range(k):
                walk(weight / k)
        else:
            st = v >> 2
            if st == 3:
                n = next(it)
                while n == 15:
                    st += 15
                    n = next(it)
                st += n
            w[st] = w.get(st, 0) + weight
    try:
        walk(1.0)
    except (StopIteration, RecursionError):
        pass
    return max(w, key=w.get) if w else 0


def render(z, size):
    import numpy as np
    names = set(z.namelist())
    if sum(z.getinfo(n).file_size for n in names if n.endswith('.model')) > MAX_MODEL:
        raise SystemExit('model too big')

    # filament colors, extruder of each object and part, and what is on the first plate
    fil, ext, plate = [], {}, set()
    try:
        fil = [rgb(c) for c in json.loads(z.read('Metadata/project_settings.config'))['filament_colour']]
    except (KeyError, ValueError):
        pass
    try:
        cfg = ET.fromstring(z.read('Metadata/model_settings.config'))
        meta = lambda e, k: next((m.get('value') for m in e.findall('metadata') if m.get('key') == k), None)
        for o in cfg.findall('object'):
            oe = meta(o, 'extruder') or '1'
            ext[o.get('id'), None] = int(oe)
            for p in o.findall('part'):
                pe = meta(p, 'extruder') or '0'
                skip = p.get('subtype', 'normal_part') != 'normal_part'
                ext[o.get('id'), p.get('id')] = -1 if skip else int(pe) or int(oe)
        for p in cfg.findall('plate'):
            plate = {meta(i, 'object_id') for i in p.findall('model_instance')}
            if plate:
                break
    except (KeyError, ValueError, ET.ParseError):
        pass

    attr = lambda tag, k: (lambda m: m[1].decode() if m else None)(re.search(rb'[\s:]' + k + rb'\s*=\s*"([^"]*)"', tag))
    num = rb'"\s*([^"\s]+)\s*"'
    VX = re.compile(rb'<(?:\w+:)?vertex\s+x=' + num + rb'\s+y=' + num + rb'\s+z=' + num)
    TR = re.compile(rb'<(?:\w+:)?triangle\s+v1=' + num + rb'\s+v2=' + num + rb'\s+v3=' + num + rb'([^>]*)>')
    OB = re.compile(rb'<(?:\w+:)?object\s[^>]*>')
    docs = {}

    def matrix(s):
        m = np.eye(4)
        if s:
            m[:, :3] = np.array(s.split(), float).reshape(4, 3)
        return m

    def load(path):
        if path in docs:
            return docs[path]
        data = z.read(path)
        mats = {}
        for m in re.finditer(rb'<(?:\w+:)?(basematerials|colorgroup)\s([^>]*)>(.*?)</(?:\w+:)?\1>', data, re.S):
            mats[attr(b' ' + m[2], b'id')] = [rgb(c.decode()) for c in re.findall(rb'color="([^"]*)"', m[3])]
        objs = {}
        for m in OB.finditer(data):
            end = re.compile(rb'</(?:\w+:)?object>').search(data, m.end())
            objs[attr(m[0], b'id')] = (m[0], m.end(), end.start() if end else len(data))
        docs[path] = data, mats, objs
        return docs[path]

    V, C = [], []

    def mesh(path, oid, mat, top, part):
        data, mats, objs = load(path)
        tag, a, b = objs[oid]
        e = ext.get((top, part), ext.get((top, None), 1))
        if e < 0 or attr(tag, b'type') in ('support', 'other'):
            return
        v = np.array(VX.findall(data, a, b), dtype='S32').astype(float)
        t = TR.findall(data, a, b)
        if not len(v) or not t:
            return
        pid, pix = attr(tag, b'pid'), attr(tag, b'pindex')

        def pick(p, i):
            c = mats.get(p)
            return c[int(i or 0)] if c and int(i or 0) < len(c) else None
        base = pick(pid, pix) or (fil[min(e, len(fil)) - 1] if fil and e > 0 else (190, 190, 190))
        cache = {}

        def color(x):
            if x not in cache:
                c, s = None, b' ' + x
                pc = attr(s, b'paint_color') or attr(s, b'mmu_segmentation')
                if pc:
                    k = painted(pc)
                    c = fil[k - 1] if 0 < k <= len(fil) else None
                elif attr(s, b'p1'):
                    c = pick(attr(s, b'pid') or pid, attr(s, b'p1'))
                cache[x] = c or base
            return cache[x]
        idx = np.array([x[:3] for x in t], dtype='S12').astype(np.int64)
        v = v @ mat[:3, :3] + mat[3, :3]
        V.append(v[idx].astype(np.float32))
        C.append(np.array([color(x[3]) for x in t], dtype=np.uint8))

    def walk(path, oid, mat, top, part, depth=0):
        data, _, objs = load(path)
        if oid not in objs or depth > 16:
            return
        _, a, b = objs[oid]
        comps = re.compile(rb'<(?:\w+:)?component\s[^>]*>').findall(data, a, b)
        if not comps:
            return mesh(path, oid, mat, top, part)
        for c in comps:
            sub = (attr(c, b'path') or path).lstrip('/')
            cid = attr(c, b'objectid')
            walk(sub, cid, matrix(attr(c, b'transform')) @ mat, top, part or cid, depth + 1)

    root = '3D/3dmodel.model'
    try:
        rel = re.search(rb'<Relationship\s[^>]*3dmodel"[^>]*>', z.read('_rels/.rels'))
        t = attr(rel[0], b'Target').lstrip('/')
        root = t if t in names else root
    except (KeyError, TypeError, AttributeError):
        pass
    data = load(root)[0]
    items = [(attr(i, b'objectid'), attr(i, b'transform'), attr(i, b'printable'))
             for i in re.findall(rb'<(?:\w+:)?item\s[^>]*>', data)]
    sel = [i for i in items if i[0] in plate] or items
    sel = [i for i in sel if i[2] != '0'] or sel
    for oid, tr, _ in sel:
        walk(root, oid, matrix(tr), oid, None)
    P, C = np.concatenate(V), np.concatenate(C)
    docs.clear()

    # orthographic camera, higher for flat models
    dim = np.ptp(P.reshape(-1, 3), axis=0)
    flat = dim[2] < 0.15 * max(dim[0], dim[1])
    az, el = np.radians((-20, 62) if flat else (-35, 35))
    right = np.array([np.cos(az), -np.sin(az), 0])
    back = np.array([-np.sin(az) * np.cos(el), -np.cos(az) * np.cos(el), np.sin(el)])
    up = np.cross(back, right)
    n = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0])
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12
    n[(n @ back) < 0] *= -1
    Q = (P @ np.stack([right, up, back]).T).astype(np.float32)
    lo, hi = Q.reshape(-1, 3).min(0), Q.reshape(-1, 3).max(0)
    R = size * 2
    sc = (R - 3) / max(hi[0] - lo[0], hi[1] - lo[1], 1e-6)
    W, H = int((hi[0] - lo[0]) * sc) + 3, int((hi[1] - lo[1]) * sc) + 3
    Q[..., 0] = (Q[..., 0] - lo[0]) * sc + 1
    Q[..., 1] = (hi[1] - Q[..., 1]) * sc + 1
    Q[..., 2] = (Q[..., 2] - lo[2]) / max(hi[2] - lo[2], 1e-6)

    # z-buffer by sampling: a grid (longest side x height) over each triangle
    L = np.stack([np.hypot(*(Q[:, (i + 1) % 3, :2] - Q[:, i, :2]).T) for i in range(3)], 1)
    k = L.argmax(1)
    ar = np.arange(len(Q))
    A, B, D = Q[ar, k], Q[ar, (k + 1) % 3], Q[ar, (k + 2) % 3]
    long_ = L[ar, k]
    area = np.abs((B[:, 0] - A[:, 0]) * (D[:, 1] - A[:, 1]) - (B[:, 1] - A[:, 1]) * (D[:, 0] - A[:, 0]))
    nu = np.ceil(long_ * 1.4).astype(np.int64) + 1
    nv = np.ceil(area / np.maximum(long_, 1e-6) * 1.4).astype(np.int64) + 1
    cnt = nu * nv
    zb = np.zeros(W * H, np.uint64)
    cum = np.cumsum(cnt)
    s = 0
    while s < len(Q):
        e = max(s + 1, int(np.searchsorted(cum, (cum[s - 1] if s else 0) + 4_000_000)))
        t = np.repeat(np.arange(s, e), cnt[s:e])
        j = np.arange(len(t)) - np.repeat(cum[s:e] - cnt[s:e] - (cum[s - 1] if s else 0), cnt[s:e])
        u = ((j % nu[t] + .5) / nu[t]).astype(np.float32)[:, None]
        w = ((j // nu[t] + .5) / nv[t]).astype(np.float32)[:, None]
        p = (A[t] * (1 - u) + B[t] * u) * (1 - w) + D[t] * w
        key = ((p[:, 2].astype(np.float64) * 4e9).clip(0, 4e9).astype(np.uint64) << np.uint64(32)) | (t + 1).astype(np.uint64)
        np.maximum.at(zb, p[:, 1].astype(np.int64) * W + p[:, 0].astype(np.int64), key)
        s = e
    tri = (zb & np.uint64(0xffffffff)).astype(np.int64)
    hit = tri > 0
    light = -0.45 * right + 0.55 * up + 0.7 * back
    light /= np.linalg.norm(light)
    sh = 0.5 + 0.55 * np.clip(n @ light, 0, 1)
    out = np.zeros((W * H, 4), np.uint8)
    tt = tri[hit] - 1
    # blacks a bit lighter, to see the relief
    out[hit, :3] = ((C[tt] * 0.9 + 18) * sh[tt, None]).clip(0, 255)
    out[hit, 3] = 255
    return Image.fromarray(out.reshape(H, W, 4), 'RGBA')


def install():
    """The code goes inside the entry: Nautilus runs thumbnailers in a sandbox without the home folder."""
    import base64, os, pathlib, zlib
    code = base64.b64encode(zlib.compress(pathlib.Path(__file__).read_bytes(), 9)).decode()
    data = pathlib.Path(os.environ.get('XDG_DATA_HOME') or pathlib.Path.home() / '.local/share')
    entry = data / 'thumbnailers/3mf.thumbnailer'
    entry.parent.mkdir(parents=True, exist_ok=True)
    entry.write_text(f'''# Written by thumbnails-3mf.py --install
[Thumbnailer Entry]
TryExec=/usr/bin/python3
Exec=/usr/bin/python3 -I -c "import base64,zlib;exec(zlib.decompress(base64.b64decode('{code}')))" %i %o %s
MimeType=model/3mf;application/vnd.ms-package.3dmanufacturing-3dmodel+xml;
''')


def main():
    if sys.argv[1:] == ['--install']:
        return install()
    src, dst, size = sys.argv[1], sys.argv[2], int(sys.argv[3])
    with zipfile.ZipFile(src) as z:
        im = embedded(z) or render(z, size)
    finish(im, size).save(dst, 'PNG')


main()
