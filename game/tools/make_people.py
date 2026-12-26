#!/usr/bin/env python3
"""MakeHuman'ın CC0 temel gövdesinden giyinik, iskeletli insanlar üretir.
Kullanım: python3 -I tools/make_people.py MAKEHUMAN/makehuman/data models/insan"""
import io, json, struct, sys, zlib
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter

D, OUT = Path(sys.argv[1]), Path(sys.argv[2])

def load_obj(path):
    v, vt, f, g = [], [], {}, 'x'
    for l in open(path):
        p = l.split()
        if not p: continue
        if p[0] == 'v': v.append([float(x) for x in p[1:4]])
        elif p[0] == 'vt': vt.append([float(x) for x in p[1:3]])
        elif p[0] == 'g': g = p[1]
        elif p[0] == 'f':
            q = [[int(y) - 1 for y in x.split('/')[:2]] for x in p[1:]]
            f.setdefault(g, []).append(q if len(q) == 4 else q + [q[-1]])
    return np.array(v), np.array(vt), {k: np.array(x) for k, x in f.items()}

BASE, UV, F = load_obj(D / '3dobjs/base.obj')
RIG = json.load(open(D / 'rigs/default.mhskel'))
WG = json.load(open(D / 'rigs/default_weights.mhw'))['weights']

def target(name):
    d = np.zeros_like(BASE)
    for l in open(D / 'targets' / (name + '.target')):
        p = l.split()
        if len(p) == 4 and p[0].isdigit(): d[int(p[0])] = [float(x) for x in p[1:]]
    return d

KEEP = {'hips': 'root', 'spine': 'spine04', 'chest': 'spine02', 'neck': 'neck01', 'head': 'head'}
for s in 'LR':
    KEEP.update({'clav' + s: 'clavicle.' + s, 'arm' + s: 'upperarm01.' + s, 'fore' + s: 'lowerarm01.' + s, 'hand' + s: 'wrist.' + s,
                 'leg' + s: 'upperleg01.' + s, 'shin' + s: 'lowerleg01.' + s, 'foot' + s: 'foot.' + s})
NAMES = list(KEEP)
PARENT = {'hips': None, 'spine': 'hips', 'chest': 'spine', 'neck': 'chest', 'head': 'neck'}
for s in 'LR':
    PARENT.update({'clav' + s: 'chest', 'arm' + s: 'clav' + s, 'fore' + s: 'arm' + s, 'hand' + s: 'fore' + s, 'leg' + s: 'hips', 'shin' + s: 'leg' + s, 'foot' + s: 'shin' + s})
INV = {b: a for a, b in KEEP.items()}
def owner(b):
    while b not in INV: b = RIG['bones'][b]['parent']
    return INV[b]
W = np.zeros((len(BASE), len(NAMES)))
RAW = {}
for b, l in WG.items():
    a = np.array(l); RAW[b] = np.zeros(len(BASE)); RAW[b][a[:, 0].astype(int)] = a[:, 1]
    W[a[:, 0].astype(int), NAMES.index(owner(b))] += a[:, 1]
W /= np.maximum(W.sum(1, keepdims=True), 1e-9)

def joint(v, j): return v[RIG['joints'][j]].mean(0)
def head_of(v, b): return joint(v, RIG['bones'][b]['head'])
def rot(axis, a):
    x, y, z = axis / np.linalg.norm(axis); c, s = np.cos(a), np.sin(a); t = 1 - c
    return np.array([[t*x*x+c, t*x*y-s*z, t*x*z+s*y], [t*x*y+s*z, t*y*y+c, t*y*z-s*x], [t*x*z-s*y, t*y*z+s*x, t*z*z+c]])
def noise(p, k, seed=0):
    r = np.random.default_rng(seed); o = np.zeros(len(p))
    for i in range(5):
        d = r.normal(size=3); o += np.sin(p @ (d / np.linalg.norm(d)) * k * (1 + i * .37) + r.uniform(0, 6))
    return o / 5
def normals(v, q):
    n = np.zeros_like(v); fn = np.cross(v[q[:, 2]] - v[q[:, 0]], v[q[:, 3]] - v[q[:, 1]])
    for i in range(4): np.add.at(n, q[:, i], fn)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
def smooth(v, q, k, mask=None):
    e = np.concatenate([q[:, [0, 1]], q[:, [1, 2]], q[:, [2, 3]], q[:, [3, 0]]]); e = np.concatenate([e, e[:, ::-1]])
    c = np.bincount(e[:, 0], minlength=len(v))[:, None]
    for _ in range(k):
        s = np.zeros_like(v); np.add.at(s, e[:, 0], v[e[:, 1]])
        w = np.where(c > 0, s / np.maximum(c, 1), v); v = w if mask is None else np.where(mask[:, None], w, v)
    return v
def subset(q):
    u, i = np.unique(q, return_inverse=True); return u, i.reshape(q.shape)

def person(name, sex='male', old=0.0, fat=0.0, muscle=0.0, height=1.76, skin=(205, 158, 128), hair=(38, 28, 22), grey=0.0, extra=(), top=(70, 80, 95),
           pants=(45, 48, 58), shoes=(35, 28, 24), jacket=None, shirt2=(225, 225, 220), short=False, stache=0.0, beard=0.0, cap=None, bald=False, bun=False, loose=.16, collar=True, stripes=None):
    v = BASE.copy()
    for age, w in (('young', 1 - old), ('old', old)):
        if w <= 0: continue
        v += w * target(f'macrodetails/caucasian-{sex}-{age}')
        for m, mw in (('averagemuscle', 1 - abs(muscle)), ('maxmuscle' if muscle > 0 else 'minmuscle', abs(muscle))):
            for z, zw in (('averageweight', 1 - abs(fat)), ('maxweight' if fat > 0 else 'minweight', abs(fat))):
                if mw * zw > 0: v += w * mw * zw * target(f'macrodetails/universal-{sex}-{age}-{m}-{z}')
    for t, k in extra: v += k * target(t)
    body = F['body']; tg = F['helper-tights'][:, :, 0]
    eyeC = {s: v[np.unique(F[f'helper-{s.lower()}-eye'][:, :, 0])].mean(0) for s in 'LR'}
    ey = eyeC['L'][1]; mouth = (v[np.unique(F['helper-upper-teeth'][:, :, 0])][:, 1].min() + v[np.unique(F['helper-lower-teeth'][:, :, 0])][:, 1].max()) / 2
    J = {b: head_of(v, KEEP[b]) for b in NAMES}
    neck, hips, feet = J['neck'], J['hips'], v[body[:, :, 0]].reshape(-1, 3)[:, 1].min()
    bn = normals(v, body[:, :, 0])
    parts = []  # (konum, dörtgen, ağırlık, renk ya da None, uv, malzeme)

    # --- Yüz ve el dokusu: her texel'in 3B yeri bulunup boyanır ---
    N = 1024; img = np.zeros((N, N, 3)); cov = np.zeros((N, N), bool); skin = np.array(skin, float); hairc = np.array(hair, float) * (1 - grey) + np.array([170, 168, 165]) * grey
    wh = W[:, NAMES.index('head')] + W[:, NAMES.index('neck')]
    whand = W[:, NAMES.index('handL')] + W[:, NAMES.index('handR')]
    wfore = W[:, NAMES.index('foreL')] + W[:, NAMES.index('foreR')]
    vis = wh + whand + wfore
    chest = (v[:, 1] > neck[1] - .55) & (np.abs(v[:, 0]) < .75) & (np.abs(v[:, 2] - neck[2]) < 1.3)
    ok = ((wh > .3) | (whand > .02) | ((wfore > .5) if short else (whand > .02)) | chest)
    sk = body[ok[body[:, :, 0]].any(1)]
    # Yüz dokunun büyük kısmını alsın diye yüz ve el adaları yeniden yerleştirilir.
    q3, uv2 = sk[:, :, 0], UV.copy()
    ish = wh[q3].mean(1) > .5
    for on, y0, y1 in ((ish, .22, .995), (~ish, .005, .21)):
        k = np.unique(sk[on][:, :, 1]); a, b = UV[k].min(0), UV[k].max(0); uv2[k] = (UV[k] - a) / (b - a) * [.99, y1 - y0] + [.005, y0]
    both = np.intersect1d(np.unique(sk[ish][:, :, 1]), np.unique(sk[~ish][:, :, 1]))
    if len(both):  # sınırda köşeleri çoğalt
        k = np.unique(sk[ish][:, :, 1]); a, b = UV[k].min(0), UV[k].max(0); new = (UV[both] - a) / (b - a) * [.99, .775] + [.005, .22]
        m = dict(zip(both, range(len(uv2), len(uv2) + len(both)))); uv2 = np.concatenate([uv2, new]); sk = sk.copy()
        for i in np.where(ish)[0]:
            for c_ in range(4): sk[i, c_, 1] = m.get(sk[i, c_, 1], sk[i, c_, 1])
    qt = uv2[sk[:, :, 1]]
    for tri in ((0, 1, 2), (0, 2, 3)):
        for a3, a2 in zip(v[q3[:, tri]], qt[:, tri] * [N, -N] + [0, N]):
            lo, hi = np.floor(a2.min(0)).astype(int) - 1, np.ceil(a2.max(0)).astype(int) + 2
            gx, gy = np.meshgrid(np.arange(max(lo[0], 0), min(hi[0], N)), np.arange(max(lo[1], 0), min(hi[1], N)))
            m = np.array([a2[1] - a2[0], a2[2] - a2[0]]).T; dt = np.linalg.det(m)
            if abs(dt) < 1e-9 or gx.size == 0: continue
            st = np.linalg.inv(m) @ np.stack([gx.ravel() + .5 - a2[0, 0], gy.ravel() + .5 - a2[0, 1]])
            on = (st[0] > -.15) & (st[1] > -.15) & (st.sum(0) < 1.15)
            if on.any():
                s_, t_ = st[:, on]; X, Y = gx.ravel()[on], gy.ravel()[on]
                img[Y, X] = a3[0] + np.outer(s_, a3[1] - a3[0]) + np.outer(t_, a3[2] - a3[0]); cov[Y, X] = True
    P = img[cov]; ax = np.abs(P[:, 0]); front = P[:, 2] > eyeC['L'][2] - .35
    col = np.tile(skin, (len(P), 1)) * (1 + .035 * noise(P, 9)[:, None] + .03 * noise(P, 60, 3)[:, None])
    def tint(mask, c, k):
        nonlocal col; k = np.clip(mask, 0, 1)[:, None] * k; col = col * (1 - k) + np.array(c, float) * k
    soft = lambda d, a, b: np.clip((b - d) / (b - a), 0, 1)
    head = P[:, 1] > neck[1] + .3
    cheek = np.hypot((ax - .42) / .3, (P[:, 1] - ey + .45) / .3)
    tint(soft(cheek, .2, 1) * front * head, skin * [1.06, .82, .8], .35)
    tint(soft(np.hypot(ax / .22, (P[:, 1] - ey + .48) / .2), .2, 1) * front * head, skin * [1.05, .8, .78], .3)
    tint(soft(np.hypot((ax - eyeC['L'][0]) / .3, (P[:, 1] - ey) / .2), .5, 1) * front * head, skin * [.8, .68, .68], .35 + .3 * old)
    lip = np.hypot(ax / .27, (P[:, 1] - mouth) / (.085 if sex == 'male' else .1))
    tint(soft(lip, .75, 1.05) * front * head, (165, 96, 90) if sex == 'male' else (176, 62, 66), .7)
    tint(soft(np.abs(P[:, 1] - mouth), .0, .018) * (ax < .25) * front * head, (70, 30, 28), .7)
    fur = lambda k=70, s=5: .85 + .15 * noise(P * [1, .35, 1], k, s)
    byy = ey + .235 + .05 * np.sin(np.clip((ax - .1) / .5, 0, 1) * 2.6) - .03 * (ax > .5)
    tint(soft(np.abs(P[:, 1] - byy), .02, .06 if sex == 'male' else .045) * soft(-ax, -.13, -.07) * soft(ax, .5, .62) * front * head * fur(), hairc * .8, .92)
    tint(soft(np.abs(P[:, 1] - ey - .075), .0, .035) * soft(np.abs(ax - eyeC['L'][0]), .12, .2) * front * head, (30, 20, 18), .55)
    jaw = soft(P[:, 1], ey - .55, ey - .25) * soft(-P[:, 1], -(mouth - 1.0), -(mouth - .8)) * (P[:, 2] > J['head'][2] + .1) * head * (1 - soft(lip, .9, 1.3))
    jaw *= 1 - soft(np.hypot(ax / .45, (P[:, 1] - ey + .3) / .45), .7, 1.05)
    if sex == 'male': tint(jaw * (.75 + .25 * noise(P, 90, 8)), hairc * .9 + 12, .16 + .8 * beard)
    if stache: tint(soft(np.abs(P[:, 1] - (mouth + .125) + .12 * ax), .045, .085) * soft(ax, .27, .36) * front * head * fur(60, 6), hairc * .85, stache)
    # Saç sınırı
    def scalp(p):
        z = p[:, 2] - J['head'][2]; line = ey + .62 + (.35 * bald) - np.clip((.95 - z) * 1.05, 0, 1.75) - .1 * np.clip(np.abs(p[:, 0]) - .55, 0, 1)
        ear = np.hypot((p[:, 1] - ey + .15) / .42, (z - .1) / .3); side = np.abs(p[:, 0]) > .7
        s = np.clip((p[:, 1] - line) / .22, 0, 1) * np.where(side, np.clip((ear - .8) / .3, 0, 1), 1)
        if bald: s = s * np.clip((ey + .75 - p[:, 1]) / .3, 0, 1)
        return s * (p[:, 1] > mouth - .35)
    tint(scalp(P) * head * (.8 + .2 * noise(P, 80, 9)), hairc * .75, .95)
    wr = old * .5
    if wr: tint(np.clip(np.sin((P[:, 1] - ey) * 48) - .55, 0, 1) * (P[:, 1] > ey + .38) * (ax < .55) * front * head, skin * .72, wr)
    tex = np.zeros((N, N, 3)); tex[:] = skin; tex[cov] = np.clip(col, 0, 255)
    im = Image.fromarray(tex.astype('u1')).filter(ImageFilter.GaussianBlur(.6))
    u, i = np.unique(sk.reshape(-1, 2), axis=0, return_inverse=True)
    parts.append((v[u[:, 0]] , i.reshape(-1, 4), W[u[:, 0]], None, uv2[u[:, 1]] * [1, -1] + [0, 1], 0, bn[u[:, 0]]))

    # --- Giysiler ---
    tn = normals(v, tg)
    def cloth(sel, off, colr, k=0, loose_leg=None, sm=None):
        u, q = subset(tg[sel]); p = v[u].copy(); n = tn[u]
        if k: p = smooth(p, q, k, sm[u] if sm is not None else None)
        p = p + n * (off[u] if isinstance(off, np.ndarray) else off)[:, None] if isinstance(off, np.ndarray) else p + n * off
        if loose_leg is not None: p = loose_leg(p, u)
        c = colr(p) if callable(colr) else np.tile(np.array(colr, float), (len(p), 1))
        parts.append((p, q, W[u], c, None, 1, normals(p, q))); return p
    cy = v[tg].mean(1); own = np.array([NAMES[k] for k in W[tg].sum(1).argmax(1)])
    arm = np.isin(own, ['armL', 'armR', 'foreL', 'foreR', 'handL', 'handR'])
    fold = lambda base, s=0: (lambda p: np.array(base, float) * (1 + .1 * noise(p * [1, .5, 1], 5, s) + .05 * noise(p, 22, s + 1))[:, None])
    crotch = v[tg][~arm][:, :, 1]; legtop = J['legL'][1]
    # Pantolon: diz altı bol iner
    legs = (cy[:, 1] < hips[1] + .75) & ~arm & ~np.isin(own, ['footL', 'footR'])
    def wide(p, u):
        for s in 'LR':
            a, b, c = J['leg' + s], J['shin' + s], J['foot' + s]
            sd = np.sign(a[0]) * p[:, 0] > 0; t = np.clip((a[1] - p[:, 1]) / (a[1] - c[1]), 0, 1); k = (a[1] - b[1]) / (a[1] - c[1])
            axis = np.where((t < k)[:, None], a + (b - a) * (t / k)[:, None], b + (c - b) * ((t - k) / (1 - k))[:, None]); axis[:, 1] = p[:, 1]
            d = p - axis; r = np.linalg.norm(d, axis=1); want = np.interp(t, [0, .25, .5, .8, 1], [0, .72, .66, .62, .66]) * (1 + .12 * max(fat, 0))
            f = np.where(sd & (r < want) & (t > .12), 1 + (want / np.maximum(r, .05) - 1) * np.clip((t - .12) / .2, 0, 1), 1)
            p = axis * (1 - f[:, None]) + p * f[:, None] if False else np.where(sd[:, None], axis + d * f[:, None], p)
        return p
    def trouser(p, u):
        p = wide(p, u); t = np.clip((J['footL'][1] + .9 - p[:, 1]) / .9, 0, 1); p[:, 1] -= .42 * t; p[:, 2] += .06 * t; return p
    cloth(legs, .07, fold(pants, 2), 2, trouser)
    # Ayakkabı
    foot = np.isin(own, ['footL', 'footR']); toe = np.ones(len(v), bool)
    def shoe(p, u):
        p[:, 1] = np.maximum(p[:, 1], feet - .06); low = p[:, 1] < feet + .3; p[low, 1] = np.where(p[low, 1] < feet + .16, feet - .06, p[low, 1]); return p
    cloth(foot, .1, lambda p: np.where((p[:, 1] < feet + .1)[:, None], np.array([190, 185, 175.]) if name in ('mert', 'oyuncu', 'genc') else np.array([25, 22, 20.]), np.array(shoes, float)), 6, shoe)
    # Üst: gövde ve kollar
    hem = hips[1] - .1; lo = np.array([J['handL'], J['handR']])
    if short: cutarm = ~(np.isin(own, ['handL', 'handR', 'foreL', 'foreR']))
    else: cutarm = ~np.isin(own, ['handL', 'handR'])
    trunk = (cy[:, 1] > hem) & cutarm & (cy[:, 1] < neck[1] + .28) | (np.isin(own, ['armL', 'armR'] + ([] if short else ['foreL', 'foreR'])))
    def body_off(o):
        t = np.clip((v[:, 1] - hem) / 3, 0, 1); return o * (1.25 - .45 * t) + .1 * np.clip((neck[1] - .3 - v[:, 1]) / 2, 0, 1)
    if stripes:
        tc = lambda p: np.where(((np.floor(p[:, 1] * 3.2) % 2 == 0) ^ (np.floor(p[:, 0] * 3.2) % 2 == 0))[:, None], np.array(top, float), np.array(stripes, float))
    else: tc = fold(top, 4)
    def drape(p, u):
        # Kumaş göğüsten bele düşer, vücudun girintisine yapışmaz.
        w = 1 - (W[u][:, [NAMES.index(a + s) for a in ('arm', 'fore', 'hand') for s in 'LR']].sum(1))
        y0 = J['chest'][1]; below = p[:, 1] < y0
        ring = np.abs(p[:, 1] - y0) < .35; mx = np.abs(p[ring & (w > .8), 0]).max() if (ring & (w > .8)).any() else 1.5
        f = np.clip(mx * .93 / np.maximum(np.abs(p[:, 0]), .4), 1, 1.25); f = 1 + (f - 1) * w * below * np.clip((np.abs(p[:, 0]) - .5) / .5, 0, 1); p[:, 0] *= f; return p
    cloth(trunk, body_off(loose if not jacket else .1), tc if not jacket else fold(shirt2, 6), 3, drape)
    if jacket:
        opening = lambda c: np.abs(c[:, 0]) > .1 + .32 * np.clip((c[:, 1] - J['chest'][1] + .4) / 2, 0, 1)
        sel = trunk & ((cy[:, 2] < J['chest'][2]) | opening(cy) | arm)
        cloth(sel, body_off(loose + .16), fold(jacket, 7), 4, drape)
    if collar:
        # Yaka: boynu saran kısa halka
        r = [(neck[0] + np.cos(a) * .62, np.sin(a) * .66) for a in np.linspace(0, 2 * np.pi, 24, endpoint=False)]
        nk = v[(np.abs(v[:, 1] - neck[1] - .25) < .12) & (np.abs(v[:, 0]) < .9)]; rc = nk[:, 2].mean() if len(nk) else neck[2]
        rx = np.abs(nk[:, 0]).max() + .06; rz = (nk[:, 2].max() - nk[:, 2].min()) / 2 + .06; zc = (nk[:, 2].max() + nk[:, 2].min()) / 2
        p = []
        for k, (h, g) in enumerate(((-.12, 1.12), (.2, 1.0), (.2, 1.07), (-.05, 1.3))):
            for a in np.linspace(0, 2 * np.pi, 24, endpoint=False): p.append([np.cos(a) * rx * g, neck[1] + .12 + h - .16 * max(np.sin(a), 0) ** 2, zc + np.sin(a) * rz * g])
        q = [[k * 24 + i, k * 24 + (i + 1) % 24, (k + 1) * 24 + (i + 1) % 24, (k + 1) * 24 + i] for k in range(3) for i in range(24) if i not in (5, 6)]
        p = np.array(p); q = np.array(q)[:, ::-1]; w = np.zeros((len(p), len(NAMES))); w[:, NAMES.index('neck')] = .5; w[:, NAMES.index('chest')] = .5
        parts.append((p, q, w, np.tile(np.array(top if not jacket else shirt2, float) * .95, (len(p), 1)), None, 1, normals(p, q)))

    # --- Saç, kasket, göz ---
    hw = np.zeros(len(NAMES)); hw[NAMES.index('head')] = 1
    b3 = body[:, :, 0]; s = scalp(v) * (wh > .5)
    sel = b3[(s[b3].min(1) > 0) & (np.abs(bn[b3].mean(1)[:, 1]) < 2)]
    if not (cap and bald) and len(sel):
        u, q = subset(sel); thick = (.2 if sex == 'male' else .3) * s[u] * (1 + .35 * noise(v[u], 7, 11)) - .02; p = smooth(v[u], q, 2) + bn[u] * thick[:, None] + [0, .05, 0] * s[u][:, None]
        c = hairc * (1 + .22 * noise(p * [3, .7, 1], 26, 12))[:, None]; parts.append((p, q, np.tile(hw, (len(p), 1)), c, None, 1, normals(p, q)))
    def ball(cen, r, colr, cut=-9):
        p, q = [], []; a, b = 20, 11
        for i in range(b + 1):
            t = np.pi * i / b
            for k in range(a): g = 2 * np.pi * k / a; p.append([np.cos(g) * np.sin(t), np.cos(t), np.sin(g) * np.sin(t)])
        p = np.array(p); q = np.array([[i * a + k, i * a + (k + 1) % a, (i + 1) * a + (k + 1) % a, (i + 1) * a + k] for i in range(b) for k in range(a)])
        q = q[p[q][:, :, 1].mean(1) > cut]; u, q = subset(q); p = p[u] * r + cen
        c = np.array(colr, float) * (1 + .08 * noise(p, 18, 4))[:, None]; parts.append((p, q, np.tile(hw, (len(p), 1)), c, None, 1, normals(p, q)))
    hv = v[(wh > .5) & (v[:, 1] > ey)]; ct = np.array([0, ey + .55, (hv[:, 2].max() + hv[:, 2].min()) / 2]); rx, rz = np.abs(hv[:, 0]).max(), (hv[:, 2].max() - hv[:, 2].min()) / 2
    if cap:
        ht = hv[:, 1].max() - ct[1]; ball(ct + [0, .0, .02], [rx + .16, ht + .17, rz + .17], cap, -.05); ball(ct + [0, .06, rz * .72], [rx * .85, .07, .72], np.array(cap) * .85)
    if bun: ball(ct + [0, .1, -rz - .12], [.42, .4, .36], hairc)
    ev, _, ef = load_obj(D / 'eyes/high-poly/high-poly.obj')
    q = np.concatenate(list(ef.values()))[:, :, 0]
    for sd in 'LR':
        he = v[np.unique(F[f'helper-{sd.lower()}-eye'][:, :, 0])]; c0 = (he.max(0) + he.min(0)) / 2; r = (he.max(0) - he.min(0)).mean() / 2 * .985
        p, qq = [], []; a, b = 28, 18
        for i in range(b + 1):
            t = np.pi * (i / b) ** 1.6
            for k in range(a): g = 2 * np.pi * k / a; p.append([np.cos(g) * np.sin(t), np.sin(g) * np.sin(t), np.cos(t)])
        p = np.array(p); qq = np.array([[i * a + k, (i + 1) * a + k, (i + 1) * a + (k + 1) % a, i * a + (k + 1) % a] for i in range(b) for k in range(a)])
        d = np.hypot(p[:, 0], p[:, 1]); c = np.where((d < .19)[:, None], [8, 8, 8.], np.where((d < .46)[:, None], [74, 46, 26.], np.where((d < .52)[:, None], [35, 24, 18.], [222, 214, 206.]))); c[p[:, 2] < 0] = [200, 180, 170]
        parts.append((p * r + c0, qq, np.tile(hw, (len(p), 1)), c, None, 2, p.copy()))

    # --- Poz: parmaklar kıvrık, kollar aşağıda ---
    X = {}
    for s in 'LR':
        for f in range(1, 6):
            h = [head_of(v, f'finger{f}-{k}.{s}') for k in (1, 2, 3)]
            RAW_ = [RAW.get(f'finger{f}-{k}.{s}', np.zeros(len(BASE))) for k in (1, 2, 3)]
            X[s, f] = (h, RAW_)
    def curl(p, idx):
        p = p.copy()
        for s in 'LR':
            pn = np.cross(X[s, 2][0][0] - J['hand' + s], X[s, 5][0][0] - J['hand' + s]) * (1 if s == 'L' else -1)
            for f in range(1, 6):
                h, w = X[s, f]; M = np.eye(3); T = np.zeros(3); acc = np.zeros_like(p); tot = np.zeros(len(p)); src = p.copy()
                d = h[2] - h[0]; axis = np.cross(d, pn) * (-1)
                for k in range(3):
                    R = rot(axis, np.radians([14, 26, 22][k] if f > 1 else [-4, 6, 8][k])); c = M @ h[k] + T; M2 = R @ M; T = c - M2 @ h[k]; M = M2
                    ww = w[k][idx]; acc += ww[:, None] * (src @ M.T + T); tot += ww
                p = acc + src * (1 - tot)[:, None]
        return p
    A = {}
    for s in 'LR':
        sg = 1 if s == 'L' else -1; d = J['fore' + s] - J['arm' + s]; a = np.arctan2(d[0] * sg, -d[1]); R1 = rot(np.array([0, 0, 1.]), -sg * (a - .13))
        d2 = R1 @ (J['hand' + s] - J['fore' + s]); a2 = np.arctan2(d2[0] * sg, -d2[1]); A[s] = (R1, rot(np.array([0, 0, 1.]), -sg * (a2 - .05)) @ R1)
    def pose(p, w, n=None):
        o = p * 0; on = p * 0 if n is not None else None
        for k, b in enumerate(NAMES):
            s = b[-1]; M, T = np.eye(3), np.zeros(3)
            if b[:-1] in ('arm', 'fore', 'hand') and s in 'LR':
                R1, R2 = A[s]; e = R1 @ (J['fore' + s] - J['arm' + s]) + J['arm' + s]
                M, T = (R1, J['arm' + s] - R1 @ J['arm' + s]) if b[:-1] == 'arm' else (R2, e - R2 @ J['fore' + s])
            if b[:-1] in ('leg', 'shin') and s in 'LR':
                sg = 1 if s == 'L' else -1; M = rot(np.array([0, 0, 1.]), -sg * .085); T = J['leg' + s] - M @ J['leg' + s]
            if b[:-1] == 'foot' and s in 'LR':
                sg = 1 if s == 'L' else -1; R = rot(np.array([0, 0, 1.]), -sg * .085); T = R @ (J['foot' + s] - J['leg' + s]) + J['leg' + s] - J['foot' + s]
            o += w[:, [k]] * (p @ M.T + T)
        return o
    scale = height / (hv[:, 1].max() - feet)
    joints = {b: pose(J[b][None], np.eye(len(NAMES))[[k]])[0] for k, b in enumerate(NAMES)}
    root = np.array([0, feet + .02, J['hips'][2]]); tr = lambda p: (p - root) * scale
    out = []
    for n, (p, q, w, c, uv, mt, nn) in enumerate(parts):
        if n == 0: p = curl(p, u0 := np.unique(sk.reshape(-1, 2), axis=0)[:, 0])
        p2 = pose(p, w); fn = normals(p2, q) if mt != 2 else nn
        if n == 0:  # dikiş yerlerinde ışık kırılmasın
            acc = np.zeros((len(v), 3)); np.add.at(acc, u0, fn); fn = acc[u0]; fn /= np.maximum(np.linalg.norm(fn, axis=1, keepdims=True), 1e-9)
        out.append((tr(p2), q, w, c, uv, mt, fn))
    write(OUT / f'{name}.glb', out, {b: tr(x) for b, x in joints.items()}, im)
    print(name, sum(len(o[1]) * 2 for o in out), 'üçgen')

def write(path, parts, joints, im):
    blob, views, acc = bytearray(), [], []
    def add(a, kind, tgt=None, norm=False):
        while len(blob) % 4: blob.append(0)
        a = np.ascontiguousarray(a); views.append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': a.nbytes, **({'target': tgt} if tgt else {})}); blob.extend(a.tobytes())
        d = {'bufferView': len(views) - 1, 'componentType': {'f4': 5126, 'u2': 5123, 'u1': 5121, 'u4': 5125}[a.dtype.str[1:]], 'count': len(a), 'type': kind}
        if norm: d['normalized'] = True
        if kind == 'VEC3' and a.dtype.kind == 'f': d['min'] = a.min(0).tolist(); d['max'] = a.max(0).tolist()
        acc.append(d); return len(acc) - 1
    prims = []
    for mt in (0, 1, 2):
        g = [p for p in parts if p[5] == mt]; o = 0; ix, cat = [], lambda k: np.concatenate([p[k] for p in g])
        for p in g: q = p[1] + o; ix += [q[:, [0, 1, 2]], q[:, [0, 2, 3]]]; o += len(p[0])
        ix = np.concatenate(ix); ix = ix[(ix[:, 0] != ix[:, 1]) & (ix[:, 1] != ix[:, 2]) & (ix[:, 0] != ix[:, 2])]
        w = cat(2); top = np.argsort(-w, axis=1)[:, :4]; ww = np.take_along_axis(w, top, 1); ww /= ww.sum(1, keepdims=True); top = np.where(ww > 0, top, 0)
        at = {'POSITION': add(cat(0).astype('<f4'), 'VEC3', 34962), 'NORMAL': add(cat(6).astype('<f4'), 'VEC3', 34962), 'JOINTS_0': add(top.astype('u1'), 'VEC4', 34962), 'WEIGHTS_0': add(ww.astype('<f4'), 'VEC4', 34962)}
        if mt == 0: at['TEXCOORD_0'] = add(cat(4).astype('<f4'), 'VEC2', 34962)
        else:
            c = np.clip(cat(3), 0, 255) / 255; at['COLOR_0'] = add((np.concatenate([c, np.ones((len(c), 1))], 1) * 65535).astype('<u2'), 'VEC4', 34962, True)
        prims.append({'attributes': at, 'indices': add(ix.ravel().astype('<u4'), 'SCALAR', 34963), 'material': mt})
    ib = np.tile(np.eye(4), (len(NAMES), 1, 1))
    for i, b in enumerate(NAMES): ib[i, 3, :3] = -joints[b]
    ibm = add(ib.reshape(-1, 16).astype('<f4'), 'MAT4')
    b = io.BytesIO(); im.save(b, 'JPEG', quality=88)
    while len(blob) % 4: blob.append(0)
    views.append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': b.tell()}); blob.extend(b.getvalue())
    nodes = [{'name': n, 'translation': (joints[n] - (joints[PARENT[n]] if PARENT[n] else 0)).tolist(), 'children': [NAMES.index(k) for k in NAMES if PARENT[k] == n]} for n in NAMES]
    for n in nodes:
        if not n['children']: del n['children']
    nodes += [{'name': 'govde', 'mesh': 0, 'skin': 0}]
    j = {'asset': {'version': '2.0'}, 'scene': 0, 'scenes': [{'nodes': [0, len(NAMES)]}], 'nodes': nodes, 'skins': [{'joints': list(range(len(NAMES))), 'inverseBindMatrices': ibm, 'skeleton': 0}],
         'meshes': [{'primitives': prims}], 'accessors': acc, 'bufferViews': views, 'images': [{'bufferView': len(views) - 1, 'mimeType': 'image/jpeg'}], 'textures': [{'source': 0}],
         'materials': [{'name': 'ten', 'pbrMetallicRoughness': {'baseColorTexture': {'index': 0}, 'metallicFactor': 0, 'roughnessFactor': .62}},
                       {'name': 'kumas', 'doubleSided': True, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .92}}, {'name': 'goz', 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .12}}]}
    while len(blob) % 4: blob.append(0)
    j['buffers'] = [{'byteLength': len(blob)}]; t = json.dumps(j).encode(); t += b' ' * (-len(t) % 4)
    path.write_bytes(struct.pack('<4sII', b'glTF', 2, 28 + len(t) + len(blob)) + struct.pack('<I4s', len(t), b'JSON') + t + struct.pack('<I4s', len(blob), b'BIN\0') + blob)

PEOPLE = {
    'oyuncu': dict(muscle=.2, height=1.79, top=(52, 78, 104), pants=(43, 52, 70), shoes=(215, 210, 200), beard=.25, loose=.2, collar=False),
    'riza': dict(old=.75, height=1.70, fat=.15, grey=.9, cap=(92, 86, 78), jacket=(98, 92, 84), shirt2=(176, 184, 192), pants=(74, 70, 64), stache=.95, skin=(208, 160, 134)),
    'cengiz': dict(old=.2, height=1.80, fat=.45, muscle=.2, jacket=(28, 30, 38), shirt2=(196, 196, 200), pants=(30, 32, 40), beard=.75, stache=.8, hair=(18, 14, 12), skin=(196, 146, 114), extra=[('nose/nose-hump-incr', .6)]),
    'mert': dict(height=1.75, fat=-.35, muscle=-.3, top=(122, 40, 42), pants=(52, 66, 92), shoes=(230, 228, 224), hair=(62, 42, 28), loose=.26, collar=False),
    'nurten': dict(sex='female', old=.35, height=1.62, fat=.15, jacket=(118, 78, 92), shirt2=(194, 184, 172), pants=(52, 46, 52), hair=(72, 42, 26), bun=True, skin=(218, 172, 146), loose=.12),
    'haydar': dict(old=.4, height=1.74, fat=.7, top=(140, 166, 184), pants=(60, 58, 54), grey=.35, stache=1.0, hair=(28, 22, 18), short=True, bald=True, skin=(198, 146, 114)),
    'bekir': dict(old=.55, height=1.72, fat=-.1, muscle=.3, cap=(66, 72, 62), top=(118, 62, 50), pants=(82, 74, 58), stache=.9, grey=.5, skin=(186, 130, 98)),
    'genc': dict(sex='female', height=1.67, fat=-.1, top=(170, 132, 62), pants=(62, 84, 116), shoes=(235, 235, 232), hair=(44, 28, 20), bun=True, loose=.1, collar=False, skin=(222, 176, 148)),
}
if __name__ == '__main__':
    OUT.mkdir(parents=True, exist_ok=True)
    only = sys.argv[3].split(',') if len(sys.argv) > 3 else PEOPLE
    for k in only: person(k, **PEOPLE[k])
