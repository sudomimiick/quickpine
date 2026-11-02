#!/usr/bin/env python3
# Depth maps for the interactive wallpaper (Quickshell desktop, GPL-3.0).
#
# For each picture this writes, into one cached folder:
#   layers.png  three 8-bit maps in one picture-sized image (one texture for the
#               shader):
#                 red    how each pixel of the backdrop moves as the view swings
#                        round the subject: 0.5 still, 1 the most with the
#                        camera, below 0.5 against it (nearer than the subject)
#                 green  the same for the subject itself (it barely moves)
#                 blue   the subject (soft at the edges: hair). None for flat
#                        graphics, which simply move by their depth.
#   fill.jpg    the picture with the near part painted out from its surroundings,
#               so the background has something to show behind its edge
#               (only with a near part)
#   meta.json   what it was made from, and whether a near part was found
#   preview.jpg (with --preview) picture · depth · near part · fill, to judge it
#
# Two small models do the work, on the CPU through ONNX Runtime, each
# downloaded once and checked against its SHA-256:
#   Depth Anything V2 Small (Apache-2.0, ~99 MB)   how far away everything is
#   IS-Net general use (DIS, Apache-2.0, ~179 MB)  the subject's outline, down to
#                                                  single strands of hair
# A picture takes about five seconds. Pictures without a clear subject (a
# landscape, say) fall back to a cut made from the depth alone, and flat
# graphics to a plain depth warp. --no-separator skips IS-Net entirely.
# Needs: python-onnxruntime-cpu (which brings numpy, pillow and scipy).
#
#   depth.py PICTURE...            prepare these (instant if already cached)
#   depth.py --all FOLDER          every picture in a folder, 3 levels deep
#   depth.py --check               is everything installed? is the model here?
#   options: --cache DIR --models DIR --max PX --threads N --force --preview
#            --no-separator
#
# For the shell it prints one line per event, tab-separated:
#   P  picture  stage [percent]     stage: download · download-separator ·
#                                          depth · subject · fill
#   D  picture  folder  layered|flat  range  nearest
#        done; flat: no subject, no fill.jpg. range: the most anything moves (in
#        camera-swing units), nearest: the backdrop's lowest motion (-1 … 1)
#   X  picture  message             failed (the normal wallpaper stays)
# Exit status: 0 all done · 1 some failed · 2 something isn't installed.

import argparse
import hashlib
import json
import os
import sys
import tempfile
import time
import urllib.request

CONTRACT = "qs-depth-9"
MODEL_FILE = "depth_anything_v2_vits_dynamic.onnx"
MODEL_URL = "https://github.com/fabio-sim/Depth-Anything-ONNX/releases/download/v2.0.0/" + MODEL_FILE
MODEL_SHA256 = "46c4e8eeda3a27f34701831b6a2ec7753d7b38779b215acb5633424703deed8f"
SEP_FILE = "isnet-general-use.onnx"
SEP_URL = "https://github.com/danielgatis/rembg/releases/download/v0.0.0/" + SEP_FILE
SEP_SHA256 = "60920e99c45464f2ba57bee2ad08c919a52bbf852739e96947fbb4358c0d964a"
SEP_SIDE = 1024
MODEL_SIDE = 518            # the model's working size (short side), a multiple of 14
MODEL_LONG_MAX = 1036       # keep very wide pictures from taking forever
EXTS = (".jpg", ".jpeg", ".png", ".webp", ".bmp", ".avif", ".jxl")
INSTALL_HINT = "install python-onnxruntime-cpu: sudo pacman -S python-onnxruntime-cpu"


def out(*fields):
    print("\t".join(str(f) for f in fields), flush=True)


def cache_home():
    return os.environ.get("XDG_CACHE_HOME") or os.path.join(os.path.expanduser("~"), ".cache")


def key_for(path, longest, separator=True):
    st = os.stat(path)
    s = f"{os.path.realpath(path)}\0{st.st_size}\0{st.st_mtime_ns}\0{longest}\0{int(separator)}\0{CONTRACT}"
    return hashlib.md5(s.encode()).hexdigest()


def cached(folder):
    """The folder's meta.json if it's complete and current, else None."""
    try:
        with open(os.path.join(folder, "meta.json")) as f:
            meta = json.load(f)
        ok = meta.get("contract") == CONTRACT and os.path.isfile(os.path.join(folder, "layers.png"))
        if ok and meta.get("subject"):
            ok = os.path.isfile(os.path.join(folder, "fill.jpg"))
        return meta if ok else None
    except (OSError, ValueError):
        return None


# ── the model ───────────────────────────────────────────────────────────────

def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def ensure_model(models, who, file=MODEL_FILE, url=MODEL_URL, digest=MODEL_SHA256, stage="download"):
    path = os.path.join(models, file)
    if os.path.isfile(path):
        return path
    os.makedirs(models, exist_ok=True)
    fd, tmp = tempfile.mkstemp(prefix=".download-", dir=models)
    try:
        with urllib.request.urlopen(url, timeout=60) as r, os.fdopen(fd, "wb") as f:
            total = int(r.headers.get("Content-Length") or 0)
            done, last = 0, -1
            while True:
                block = r.read(1 << 20)
                if not block:
                    break
                f.write(block)
                done += len(block)
                pct = done * 100 // total if total else 0
                if pct != last:
                    out("P", who, stage, pct)
                    last = pct
        if sha256(tmp) != digest:
            raise RuntimeError("the downloaded model doesn't match its checksum")
        os.replace(tmp, path)
        return path
    finally:
        if os.path.exists(tmp):
            os.remove(tmp)


class Depth:
    def __init__(self, model, threads):
        import onnxruntime as ort
        opts = ort.SessionOptions()
        opts.intra_op_num_threads = threads
        opts.inter_op_num_threads = 1
        self.session = ort.InferenceSession(model, opts, providers=["CPUExecutionProvider"])
        self.input = self.session.get_inputs()[0].name

    def __call__(self, img):
        import numpy as np
        from PIL import Image
        w, h = img.size
        s = MODEL_SIDE / min(w, h)
        mw = max(MODEL_SIDE, min(MODEL_LONG_MAX, round(w * s / 14) * 14))
        mh = max(MODEL_SIDE, min(MODEL_LONG_MAX, round(h * s / 14) * 14))
        x = np.asarray(img.resize((mw, mh), Image.BICUBIC), dtype=np.float32) / 255.0
        x = (x - np.array([0.485, 0.456, 0.406], np.float32)) / np.array([0.229, 0.224, 0.225], np.float32)
        x = x.transpose(2, 0, 1)[None]
        d = self.session.run(None, {self.input: np.ascontiguousarray(x)})[0][0]
        # back to the picture's size
        d = np.asarray(Image.fromarray(d.astype(np.float32), "F").resize((w, h), Image.BICUBIC))
        if not np.isfinite(d).all() or float(d.max() - d.min()) < 1e-6:
            raise RuntimeError("the depth came out flat")
        lo, hi = np.percentile(d, [1, 99])
        return np.clip((d - lo) / max(hi - lo, 1e-6), 0, 1).astype(np.float32)


class Separator:
    """IS-Net: how much each pixel belongs to the picture's subject, 0 … 1, soft
    at the edges (hair). Prepared the way rembg feeds it (scaled to 1024², to
    0…1 by the brightest value, then shifted by 0.5)."""

    def __init__(self, model, threads):
        import onnxruntime as ort
        opts = ort.SessionOptions()
        opts.intra_op_num_threads = threads
        opts.inter_op_num_threads = 1
        self.session = ort.InferenceSession(model, opts, providers=["CPUExecutionProvider"])
        self.input = self.session.get_inputs()[0].name

    def __call__(self, img):
        import numpy as np
        from PIL import Image
        w, h = img.size
        x = np.asarray(img.resize((SEP_SIDE, SEP_SIDE), Image.LANCZOS), dtype=np.float32)
        x = x / max(float(x.max()), 1e-6) - 0.5
        x = x.transpose(2, 0, 1)[None]
        a = self.session.run(None, {self.input: np.ascontiguousarray(x)})[0][0, 0]
        a = (a - a.min()) / max(float(a.max() - a.min()), 1e-6)
        a = np.asarray(Image.fromarray(a.astype(np.float32), "F").resize((w, h), Image.BILINEAR))
        return np.clip(a, 0, 1).astype(np.float32)


def separated(alpha, depth):
    """The subject as IS-Net sees it, as a soft matte, or None when it found
    nothing that reads as one (too small, nearly everything, or not nearer than
    what's around it, as in most landscapes)."""
    import numpy as np
    from scipy import ndimage
    h, w = alpha.shape
    # quiet the faint haze it leaves on the background
    a = np.clip((alpha - 0.04) / 0.96, 0, 1)
    solid = a > 0.5
    labels, n = ndimage.label(solid)
    if n == 0:
        return None, None, {"reason": "the separator found nothing"}
    sizes = ndimage.sum(solid, labels, range(1, n + 1))
    keep = np.zeros(n + 1, bool)
    keep[1:] = sizes >= 0.002 * h * w
    solid = keep[labels]
    frac = float(solid.mean())
    info = {"method": "separator", "subject": round(frac, 3)}
    if frac < 0.02:
        return None, None, dict(info, reason="the subject is too small")
    if frac > 0.85:
        return None, None, dict(info, reason="the subject is nearly all of it")
    # it should stand in front of what's around it
    ring = ndimage.binary_dilation(solid, iterations=max(4, round(max(h, w) * 0.03))) & ~solid
    inside, around = float(np.median(depth[solid])), float(np.median(depth[ring])) if ring.any() else 0.0
    info["in_front"] = round(inside - around, 3)
    if inside - around < 0.04:
        return None, None, dict(info, reason="the subject isn't in front of its surroundings")
    # soft bits that belong to nothing kept (a second, tiny "subject") go too
    grown = ndimage.binary_dilation(solid, iterations=max(6, round(max(h, w) / 80)))
    a = a * grown
    # the subject and everything as near as most of it hold still
    info["threshold"] = round(float(np.percentile(depth[solid], 20)), 3)
    return a.astype(np.float32), solid, info


# ── from depth to subject and fill ──────────────────────────────────────────

def box(a, r):
    from scipy.ndimage import uniform_filter
    return uniform_filter(a, size=2 * r + 1, mode="reflect")


def guided(guide, p, r, eps):
    # He et al.'s guided filter: smooths p but keeps the edges of guide, so the
    # depth's (blurry, model-sized) edges snap to the picture's real ones
    mi, mp = box(guide, r), box(p, r)
    a = (box(guide * p, r) - mi * mp) / (box(guide * guide, r) - mi * mi + eps)
    b = mp - a * mi
    return box(a, r) * guide + box(b, r)


def otsu(values):
    import numpy as np
    hist, edges = np.histogram(values, bins=256, range=(0, 1))
    hist = hist.astype(np.float64)
    centres = (edges[:-1] + edges[1:]) / 2
    w0 = np.cumsum(hist)
    w1 = w0[-1] - w0
    m0 = np.cumsum(hist * centres) / np.maximum(w0, 1)
    m1 = ((hist * centres).sum() - np.cumsum(hist * centres)) / np.maximum(w1, 1)
    between = w0 * w1 * (m0 - m1) ** 2
    return float(centres[int(np.argmax(between))])


def smoothstep(a, b, x):
    import numpy as np
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def subject(depth):  # the fallback: a cut made from the depth alone
    """The near part, as a soft matte: whatever stands in front of a sharp step in
    depth (a person, a tree, a doorway's frame, the ground they stand on). None
    when there's no such step, as in flat graphics and text, which then simply
    move by their depth."""
    import numpy as np
    from scipy import ndimage
    h, w = depth.shape
    t = otsu(depth)
    near = depth > t
    labels, n = ndimage.label(near)
    if n == 0:
        return None, {"reason": "nothing near"}
    sizes = ndimage.sum(near, labels, range(1, n + 1))
    keep = np.zeros(n + 1, bool)
    keep[1:] = sizes >= 0.002 * h * w   # specks don't count
    mask = keep[labels]
    frac = float(mask.mean())
    info = {"method": "depth", "threshold": round(t, 3), "near": round(frac, 3)}
    if frac < 0.02:
        return None, dict(info, reason="the near part is too small")
    if frac > 0.85:
        return None, dict(info, reason="the near part is nearly all of it")
    # how much of the near part's outline is a real step in depth, rather than
    # a slow slope (a smooth gradient has no edge to hide anything behind)
    k = max(3, round(max(h, w) * 0.01))
    gy, gx = np.gradient(ndimage.gaussian_filter(depth, 1.0))
    outline = ndimage.binary_dilation(mask, iterations=1) & ~mask
    sharp = float((np.hypot(gx, gy)[outline] * k > 0.2).mean()) if outline.any() else 0.0
    info["sharp"] = round(sharp, 2)
    if sharp < 0.2:
        return None, dict(info, reason="no sharp step in depth (flat graphics?)")
    # a crisp edge, soft over about a pixel (anything half in would show twice:
    # once still, once moving), reaching a few pixels past the depth's edge so
    # the subject's own soft outline stays with it. Speck-sized holes are closed.
    mask = ndimage.binary_closing(mask, iterations=2)
    mask = ndimage.binary_dilation(mask, iterations=max(2, round(max(h, w) / 480)))
    m = ndimage.gaussian_filter(mask.astype(np.float32), 0.8)
    return np.clip(m, 0, 1).astype(np.float32), dict(info, mask=mask)


def push_pull(values, known):
    """Fills where known is 0 from the surroundings: averages down a pyramid,
    then blends back up, so the fill is a soft continuation of what's around."""
    import numpy as np
    from scipy.ndimage import zoom
    v = values * known[..., None]
    k = known.astype(np.float32)
    levels = []
    while min(k.shape) > 4:
        levels.append((v, k))
        hh, ww = k.shape
        if hh % 2 or ww % 2:
            v = np.pad(v, ((0, hh % 2), (0, ww % 2), (0, 0)), mode="edge")
            k = np.pad(k, ((0, hh % 2), (0, ww % 2)), mode="edge")
        v = v.reshape(v.shape[0] // 2, 2, v.shape[1] // 2, 2, -1).mean(axis=(1, 3))
        k = k.reshape(k.shape[0] // 2, 2, k.shape[1] // 2, 2).mean(axis=(1, 3))
    c = v / np.maximum(k, 1e-6)[..., None]
    if not (k > 0).any():
        c[:] = values.reshape(-1, values.shape[-1]).mean(axis=0)
    for lv, lk in reversed(levels):
        hh, ww = lk.shape
        up = zoom(c, (hh / c.shape[0], ww / c.shape[1], 1), order=1)[:hh, :ww]
        if up.shape[:2] != (hh, ww):
            up = np.pad(up, ((0, hh - up.shape[0]), (0, ww - up.shape[1]), (0, 0)), mode="edge")
        own = lv / np.maximum(lk, 1e-6)[..., None]
        a = np.clip(lk, 0, 1)[..., None]
        c = own * a + up * (1 - a)
    return c


def row_fill(values, known, depth):
    """Fills where known is False by carrying each row's background in from both
    sides, the nearer side weighing more and the farther-away (deeper) side more
    still: the strip the moving background uncovers beside a subject shows what
    really lies beside it (the sea beside the sea), not an average of the whole
    picture. A light vertical blur takes the streaks out."""
    import numpy as np
    from scipy import ndimage
    h, w = known.shape
    k = known.astype(np.float32)
    # colours a couple of pixels deep, so one stray edge pixel doesn't streak
    soft = ndimage.gaussian_filter(values * k[..., None], (2, 2, 0)) / np.maximum(ndimage.gaussian_filter(k, 2), 1e-4)[..., None]
    idx = np.broadcast_to(np.arange(w), (h, w))
    left = np.maximum.accumulate(np.where(known, idx, -1), axis=1)
    right = np.minimum.accumulate(np.where(known, idx, w)[:, ::-1], axis=1)[:, ::-1]
    has_l, has_r = left >= 0, right < w
    li, ri = np.clip(left, 0, w - 1), np.clip(right, 0, w - 1)
    rows = np.arange(h)[:, None]
    cl, cr = soft[rows, li], soft[rows, ri]
    far_l, far_r = 1.05 - depth[rows, li], 1.05 - depth[rows, ri]
    wl = np.where(has_l, far_l ** 2 / np.maximum(idx - left, 1), 0)
    wr = np.where(has_r, far_r ** 2 / np.maximum(right - idx, 1), 0)
    tot = wl + wr
    filled = (cl * wl[..., None] + cr * wr[..., None]) / np.maximum(tot, 1e-6)[..., None]
    # rows with no background at all: from above or below
    empty = tot <= 0
    if empty.any():
        filled[empty] = push_pull(values, k)[empty]
    filled = np.where(known[..., None], values, filled)
    blurred = ndimage.gaussian_filter(filled, (max(2, h / 270), 0.6, 0))
    return np.where(known[..., None], values, blurred)


# ── one picture ─────────────────────────────────────────────────────────────

def load(path, longest):
    from PIL import Image
    img = Image.open(path)
    img.draft("RGB", (longest, longest))      # JPEGs decode straight at a smaller size
    # no EXIF rotation: the shell's Image doesn't apply it either, and the layers
    # must line up with the picture exactly as it's drawn
    img = img.convert("RGB")
    w, h = img.size
    if max(w, h) > longest:
        s = longest / max(w, h)
        img = img.resize((max(1, round(w * s)), max(1, round(h * s))), Image.LANCZOS)
    return img


def prepare(path, args, net, sep):
    import numpy as np
    from PIL import Image
    from scipy import ndimage

    t0 = time.time()
    img = load(path, args.max)
    rgb = np.asarray(img, dtype=np.float32) / 255.0
    h, w = rgb.shape[:2]

    out("P", path, "depth")
    raw = net()(img)
    gray = rgb @ np.array([0.299, 0.587, 0.114], np.float32)
    r = max(4, round(max(w, h) / 240))
    depth = np.clip(guided(gray, raw, r, 1e-3), 0, 1)

    raw = depth
    out("P", path, "subject")
    matte, mask, info = None, None, {}
    if args.separator:
        matte, mask, info = separated(sep()(img), raw)
    if matte is None:
        tried = info.get("reason")
        matte, info = subject(raw)
        mask = info.pop("mask", None)
        if tried:
            info["separator"] = tried

    files = {"layers.png": None}
    fill = None
    if matte is not None:
        out("P", path, "fill")
        # Paint out the near part, learning only from what's truly behind it:
        # outside a margin round it (its outline bleeds a few pixels) and farther
        # than it, so no trace of its shape ends up in the fill.
        margin = max(4, round(max(w, h) / 160))
        hole = ndimage.binary_dilation(matte > 0.03, iterations=margin)
        known = ~hole
        if info["method"] == "depth":
            known &= raw <= info["threshold"]
        filled = row_fill(np.dstack([rgb, raw]), known, raw)
        # …but only use it where the near part has any say at all, so wisps of
        # hair leave nothing behind; everywhere else the backdrop is the picture
        # itself. (The shader takes the backdrop back out of the near part's
        # soft edge, so at rest the picture comes out exactly as it was.)
        under = smoothstep(0.0, 0.03, matte)[..., None]
        fill = np.clip(rgb * (1 - under) + filled[..., :3] * under, 0, 1)
        depth = np.clip(raw * (1 - under[..., 0]) + filled[..., 3] * under[..., 0], 0, 1)

    folder = os.path.join(args.cache, key_for(path, args.max, args.separator))
    os.makedirs(args.cache, exist_ok=True)
    tmp = tempfile.mkdtemp(prefix=".work-", dir=args.cache)
    try:
        packed = np.dstack(motion(depth, raw, mask, info, w, h) + [matte if matte is not None else np.zeros_like(raw)])
        Image.fromarray((packed * 255 + 0.5).astype(np.uint8), "RGB").save(os.path.join(tmp, "layers.png"))
        if matte is not None:
            Image.fromarray((fill * 255 + 0.5).astype(np.uint8), "RGB").save(os.path.join(tmp, "fill.jpg"), quality=92)
            files["fill.jpg"] = None
        if args.preview:
            write_preview(os.path.join(tmp, "preview.jpg"), rgb, raw, matte, fill)
        meta = {
            "contract": CONTRACT,
            "model": MODEL_FILE,
            "separator": SEP_FILE if args.separator else None,
            "source": os.path.realpath(path),
            "width": w,
            "height": h,
            "subject": matte is not None,
            "files": sorted(files),
            "info": info,
            "seconds": round(time.time() - t0, 2),
        }
        with open(os.path.join(tmp, "meta.json"), "w") as f:
            json.dump(meta, f, indent=1)
        if os.path.isdir(folder):
            import shutil
            shutil.rmtree(folder)
        os.replace(tmp, folder)
    except BaseException:
        import shutil
        shutil.rmtree(tmp, ignore_errors=True)
        raise
    return folder, meta


# How depth becomes distance and distance becomes motion: the scene is placed
# in 3D as NextKde's spatial wallpaper does (GPL-3.0, constants from its
# depthmeshgeometry.cpp), and a camera swings round the subject. A point at
# distance z then shifts on screen in proportion to 1 - R/z, R being the
# subject's distance: far things one way, the subject not at all, nearer
# things a little the other way.
FAR_DISTANCE = 3.3
DEPTH_SPAN = 1.3
NEAR_SCALE = 0.55
FAR_SCALE = 1.45


def motion(depth, raw, mask, info, w, h):
    """Signed motion for the backdrop and for the subject, -1 … 1 (1 = the most
    any pixel moves, with the camera; negative = against it), and that most as
    `range` (in units of the camera swing; the shell turns it into pixels).
    The backdrop keeps its edges: the shader looks along the motion for the
    nearest surface, so near things cover far ones properly instead of the
    map being blurred into rubber. The subject's own map is spread past its
    outline and smoothed a little, so it moves as one piece; the matte gives
    its crisp edge."""
    import numpy as np
    from scipy import ndimage
    if mask is not None and mask.any():
        pivot = float(np.median(raw[mask]))
    else:
        cy, cx = raw.shape[0] // 2, raw.shape[1] // 2
        ry, rx = max(1, raw.shape[0] // 8), max(1, raw.shape[1] // 8)
        pivot = float(np.median(raw[cy - ry:cy + ry, cx - rx:cx + rx]))
    pivot = min(max(pivot, 0.02), 0.98)
    focus = FAR_DISTANCE - pivot * DEPTH_SPAN
    info["pivot"] = round(pivot, 3)

    def shift(z):
        return (1.0 - focus / z).astype(np.float32)

    def z_back(d):
        return np.where(d >= pivot, focus - (d - pivot) * DEPTH_SPAN * NEAR_SCALE,
                        focus + (pivot - d) * DEPTH_SPAN * FAR_SCALE)

    def z_front(d):
        return focus - (d - pivot) * DEPTH_SPAN * NEAR_SCALE

    back = shift(z_back(ndimage.gaussian_filter(depth, 1.0)))
    if mask is None:
        front = back
    else:
        # the subject's depth carried outwards from its outline, then softened
        _, (iy, ix) = ndimage.distance_transform_edt(~mask, return_indices=True)
        spread = ndimage.gaussian_filter(raw[iy, ix], max(2.0, 0.0025 * max(w, h)))
        front = shift(z_front(spread))
    most = max(float(np.abs(back).max()), float(np.abs(front).max()), 1e-3)
    info["range"] = round(most, 4)
    info["nearest"] = round(float(back.min() / most), 3)
    return [0.5 + 0.5 * back / most, 0.5 + 0.5 * front / most]


def write_preview(path, rgb, depth, matte, fill):
    import numpy as np
    from PIL import Image
    h, w = depth.shape
    tw = 640
    th = max(1, round(h * tw / w))

    def tile(a):
        a = np.clip(a, 0, 1)
        if a.ndim == 2:
            a = np.repeat(a[..., None], 3, axis=2)
        return Image.fromarray((a * 255).astype(np.uint8), "RGB").resize((tw, th), Image.BILINEAR)

    tint = rgb.copy()
    if matte is not None:
        lav = np.array([0.71, 0.65, 0.88], np.float32)
        tint = rgb * (1 - 0.55 * matte[..., None]) + lav * 0.55 * matte[..., None]
    sheet = Image.new("RGB", (tw * 2, th * 2), (13, 13, 16))
    sheet.paste(tile(rgb), (0, 0))
    sheet.paste(tile(depth), (tw, 0))
    sheet.paste(tile(tint), (0, th))
    sheet.paste(tile(fill if fill is not None else rgb * 0.25), (tw, th))
    sheet.save(path, quality=88)


# ── the command line ────────────────────────────────────────────────────────

def pictures(folder):
    found = []
    base = folder.rstrip("/").count("/")
    for root, dirs, files in os.walk(folder, followlinks=True):
        if root.count("/") - base >= 3:
            dirs[:] = []
        for f in files:
            if f.lower().endswith(EXTS):
                found.append(os.path.join(root, f))
    return sorted(found, key=str.lower)


def main():
    ap = argparse.ArgumentParser(description="Depth maps for the interactive wallpaper.")
    ap.add_argument("pictures", nargs="*")
    ap.add_argument("--all", metavar="FOLDER", help="every picture in FOLDER (3 levels deep)")
    ap.add_argument("--check", action="store_true", help="is everything installed?")
    ap.add_argument("--cache", default=os.path.join(cache_home(), "quickshell", "depth"))
    ap.add_argument("--models", default=os.path.join(cache_home(), "quickshell", "models"))
    ap.add_argument("--max", type=int, default=1920, help="longest side of the results, px (default 1920)")
    ap.add_argument("--threads", type=int, default=min(4, os.cpu_count() or 2))
    ap.add_argument("--force", action="store_true", help="make them again even if cached")
    ap.add_argument("--preview", action="store_true", help="also write preview.jpg")
    ap.add_argument("--no-separator", dest="separator", action="store_false",
                    help="find the subject from depth alone (no IS-Net, ~179 MB less)")
    args = ap.parse_args()

    try:
        os.nice(10)  # the desktop comes first
    except OSError:
        pass

    if args.check:
        missing = []
        for mod, pkg in (("onnxruntime", "python-onnxruntime-cpu"), ("numpy", "python-numpy"),
                         ("PIL", "python-pillow"), ("scipy", "python-scipy")):
            try:
                __import__(mod)
            except ImportError:
                missing.append(pkg)
        model = os.path.isfile(os.path.join(args.models, MODEL_FILE))
        separator = os.path.isfile(os.path.join(args.models, SEP_FILE))
        out("OK" if not missing else "MISSING", " ".join(missing), "model" if model else "no-model",
            "separator" if separator else "no-separator")
        return 0 if not missing else 2

    todo = list(args.pictures)
    if args.all:
        todo += pictures(os.path.expanduser(args.all))
    if not todo:
        ap.print_usage()
        return 1

    state = {"net": None}

    def net():
        # the model (and onnxruntime) load only when something isn't cached yet
        if state["net"] is None:
            model = ensure_model(args.models, current["path"])
            state["net"] = Depth(model, args.threads)
        return state["net"]

    def sep():
        if state.get("sep") is None:
            model = ensure_model(args.models, current["path"], SEP_FILE, SEP_URL, SEP_SHA256, "download-separator")
            state["sep"] = Separator(model, args.threads)
        return state["sep"]

    current = {"path": ""}
    failed = 0
    for path in todo:
        path = os.path.abspath(os.path.expanduser(path))
        current["path"] = path
        try:
            folder = os.path.join(args.cache, key_for(path, args.max, args.separator))
            meta = None if args.force else cached(folder)
            if meta is None:
                folder, meta = prepare(path, args, net, sep)
            info = meta.get("info", {})
            out("D", path, folder, "layered" if meta.get("subject") else "flat",
                info.get("range", 0.25), info.get("nearest", 0))
        except ImportError as e:
            out("X", path, f"{INSTALL_HINT} ({e.name} is missing)")
            return 2
        except Exception as e:  # one bad picture shouldn't stop the rest
            failed += 1
            out("X", path, str(e) or type(e).__name__)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
