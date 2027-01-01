"""Çok nadir üç arazi arabası, hepsi kendi çizimimiz (carsdf.py): yaban, kartalkaya, zirve.
Gerçek bir modelin kopyası değildir; ölçüler bu sınıfın genel ölçüleridir.
Kullanım: python make_arazi.py CIKTI_KLASORU yaban kartalkaya zirve   (sonra convert_cars.py … arazi)"""
import sys, os
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_yerli import *

def arazi(o, d):
    af, ar, tr, R, hw, b, t, F0, R0, y0 = (o[k] for k in ('af', 'ar', 'tr', 'arch', 'hw', 'belt', 'top', 'fx', 'rx', 'y0')); yw = tr; hd = o['hood']; flare = o.get('flare', .0)
    W = C((R0, hw - .035), (R0 + .5, hw - .008), (-.4, hw), (1.0, hw - .004), (F0 - .5, hw - .018), (F0, hw - .05)); k = o.get('crease', .012)
    sect = C((y0 - .1, -.07), (y0 + .03, -.03), (y0 + .16, -.006), (b - .32, 0), (b - .175, .002), (b - .145, k), (b - .115, k), (b - .07, -.008), (b, -.026), (b + .15, -.06))
    deck = C((R0, b), (.7, b), (o['wb'] + .05, hd + .01), (F0 - .5, hd), (F0 - .08, hd - .022)); FR = C((y0, F0 - .07), (b - .5, F0 - .012), (b - .3, F0), (hd - .05, F0 - .012), (hd + .05, F0 - .05)); RR = L((y0, R0 + .01), (b, R0), (b + .2, R0))
    g0 = hw - .035; Gz = C((b - .15, g0), (b, g0 - .012), (b + .3, g0 - .045), (t, g0 - .125), (t + .1, g0 - .145)); wb, wt = o['wb'], o['wt']; Xf = L((b - .2, wb + .05), (b, wb), (t, wt), (t + .1, wt - .04)); Xr = L((b - .2, R0), (b, R0 + .004), (t, R0 + o.get('rtilt', .09)), (t + .1, R0 + o.get('rtilt', .09) + .02))
    Rf = C((R0, t - .035), (R0 + .5, t - .004), (-.5, t), (wt - .4, t - .008), (wt, t - .04)); hump = o.get('hump', .030); hz = o.get('hz', .52)
    def lower(x, y, z):
        a = np.abs(z); rho = np.minimum(np.hypot(x - af, y - yw), np.hypot(x - ar, y - yw)); lip = (.012 + flare) * np.exp(-(np.maximum(rho - R - .03, 0) / (.03 + flare * 1.1)) ** 2) * step(y, yw - .05, yw + .10)
        side = (a - (W(x) + sect(y) + lip)) * .95; bul = hump * step(hz - a, -.035, .035) * step(x, wb - .1, wb + .12)
        q = rmax(.022, rmax(.035, side, x - (FR(y) - .05 * (z / .9) ** 2 - .25 * np.maximum(a / hw - .80, 0) ** 2 * 4), RR(y) - x + .015 * (z / .9) ** 2), (y - (deck(x) - .018 * (z / .9) ** 2 + bul)) * .96, y0 - y); return q
    def green(x, y, z):
        a = np.abs(z); side = (a - (Gz(y) - .012 * ((x + .5) / 1.6) ** 2)) * .97; w = (x - (Xf(y) - .05 * (z / .8) ** 2)) * .9; r = y - (Rf(x) - .030 * (z / .7) ** 2); return np.maximum(rmax(.045, rmax(.045, side, w, (Xr(y) + .012 * (z / .8) ** 2) - x), r), b - .15 - y)
    f = lambda x, y, z: rmin(.010, lower(x, y, z), green(x, y, z)); c = Car(f); c.lower = lower; c.green = green
    O = dict(af=af, ar=ar, yw=yw, arch=R, y0=y0, plan=W, front=FR, rear=RR, fcurve=.05, rcurve=.015, tr=tr, tw=o['tw'], track=(hw - o['tw'] / 2 + o.get('dis', 0),) * 2, x0=R0)
    M = mesh(f, (R0 - .06, y0 - .04, -.0004), (F0 + .06, t + .05, hw + .12), .0150); _, M = split(M, lambda v: v[:, 2]); v, q = M; M = clean(v, q[~(abs(v[q][:, :, 2]).max(1) < 1e-4)])
    M = arches(c, M, O); BK = d.get('trim', 'black'); cr = d.get('cerceve', 'black')
    # --- Ön ve arka cam ---
    gw = lambda y: float(Gz(y)) - .075
    gl, M = split(M, (lambda P: (lambda v: np.maximum(P(v), -v[:, 0] + .2)))(end_poly(sym([(0, b + .035), (gw(b), b + .035), (gw(t - .08), t - .085), (gw(t - .08) - .03, t - .068), (0, t - .062)]), .035, 1, .2)))
    c.add('glass', c.skin(thin(gl), -.008)); q = Poly(sym([(0, b + .035), (gw(b), b + .035), (gw(t - .08), t - .085), (gw(t - .08) - .03, t - .068), (0, t - .062)]), .035).path(.035); q = q[q[:, 0] >= -1e-6]; q = np.roll(q, -int(np.argmax(np.linalg.norm(q - np.roll(q, 1, 0), axis=1))), 0)
    P = c.on('x', q[:, 0], q[:, 1], green); c.add('trim|rubber', c.sweep(P, .030, .006, False, f=green)); n = grad(green, P); A, B = np.c_[P, n], np.c_[P - n * .03, n]; A[:, 3:] = B[:, 3:] = unit(P.mean(0) * [1, 1, 0] - P); c.add('trim|black', face(np.concatenate([np.stack([A[:-1], A[1:], B[1:]], 1), np.stack([A[:-1], B[1:], B[:-1]], 1)])))
    # --- Yan: kapılar ve camlar ---
    s0 = y0 + .075; w0, w1 = b + .05, t - .125; fx, rx = o['fd'], o['rd']; slope = (wb - wt) / (t - b); ap = lambda y: wb - .055 - slope * (y - b)
    fd = [(.0, s0), (fx, s0), (fx, b - .03), (ap(b + .05) + .005, b + .05), (ap(t - .09), t - .09), (ap(t - .09) - .04, t - .068), (.0, t - .064)]; fw = [[(.060, w0), (ap(w0) - .085, w0), (ap(w1) - .062, w1), (.060, w1 + .008)]]
    e = ar + R + .075; rd = [(-.007, s0), (-.007, t - .064), (rx, t - .064), (rx, yw + .47), (rx + .05, yw + .33), (e, yw + .14), (e, s0)]; rw = [[(-.066, w0), (-.066, w1 + .008), (rx + .062, w1 + .006), (rx + .062, w0)]]
    for q_, g in (([(.004, b + .03), (.056, b + .03), (.056, t - .09), (.004, t - .09)], 'doorr'), ([(-.062, b + .03), (-.011, b + .03), (-.011, t - .09), (-.062, t - .09)], 'rearr')): a, _ = split(M, side_poly(q_, .004)); c.add(g + '_trim|black', c.skin(thin(a), .0016), True, g.replace('rr', 'rl') + '_trim|black')
    M = panel(c, M, 'doorr_paint', side_poly(fd, .02), 0, 'doorl_paint', fw, lin='doorr_trim|cloth', wmat=cr); M = panel(c, M, 'rearr_paint', side_poly(rd, .02), 0, 'rearl_paint', rw, lin='rearr_trim|cloth', wmat=cr)
    M = windows(c, M, 'body', [[(rx - .085, w0), (R0 + .30, w0), (R0 + .335, w1), (rx - .085, w1 + .004)]], None, None, cr)
    for x in (.045,): pass
    # --- Kaput, bagaj kapağı ---
    q = Poly([(wb + .12, -hz - .04), (F0 + .2, -hz - .04), (F0 + .2, hz + .04), (wb + .12, hz + .04)], .03); M = panel(c, M, 'hood_paint', (lambda q: lambda v: np.maximum(np.maximum(q(v[:, 0], v[:, 2]), hd - .055 - v[:, 1]), v[:, 1] - hd - .12))(q), lin='hood_trim|dark')
    tw_ = hw - .135; M = panel(c, M, 'body_paint', end_poly(sym([(0, y0 + .20), (tw_, y0 + .20), (tw_, b + .03), (gw(t - .1) - .035, t - .070), (0, t - .060)]), .03, -1, -R0 - .35))
    g = end_poly(sym([(0, b + .075), (gw(b) - .10, b + .075), (gw(t - .14) - .09, t - .135), (0, t - .125)]), .04, -1, -R0 - .35); a, M = split(M, g); c.add('glass', c.skin(thin(a), -.008)); q = g.q.path(.03); q = q[q[:, 0] >= -1e-6]; q = np.roll(q, -int(np.argmax(np.linalg.norm(q - np.roll(q, 1, 0), axis=1))), 0); P = c.on('-x', q[:, 0], q[:, 1], green); c.add('trim|rubber', c.sweep(P, .026, .006, False, f=green))
    wiper(c, wb + .06, -.55, .10, .50); wiper(c, wb + .06, .06, .10, .46)
    for x, n1, n2 in ((.12, 'doorr', 'doorl'), (rx + .15 if d.get('kulp2') else rx * .15, 'rearr', 'rearl')): handle(c, x, b - .085, n1, n2, d.get('kulp', 'black'), .16)
    mirror_(c, (ap(b + .1) - .130, b + .135, hw + .085), 'doorr', 'doorl', (.10, .17, .19), d.get('aynam', 'black'))
    # İç dikiz aynası: camın üstünden sarkar, camı sürücüye bakar
    q = np.array([wt + slope * .22 - .105, t - .22, 0]); c.add('trim|black', rbox(q, [.040, .068, .250], .016, 2), False); c.add('trim|mirror', rbox(q - [.0205, 0, 0], [.004, .054, .232], .0015, 1), False); c.add('trim|black', tube([q + [.01, .02, 0], q + [.035, .09, 0], q + [.02, .150, 0]], .009, 8), False)
    # Dıştan görünen menteşeler, kaput mandalları
    if d.get('mentese'):
        for x, n1, n2 in ((fx, 'doorr', 'doorl'), (-.010, 'rearr', 'rearl')):
            for y in (s0 + .13, b - .22): p = c.on('z', np.array([x - .03]), np.array([y]), lower)[0]; c.add(n1 + '_trim|black', rbox(p + [0, 0, .008], [.085, .050, .014], .004, 1), True, n2 + '_trim|black'); c.add(n1 + '_trim|dark', tube([p + [.040, -.03, .014], p + [.040, .03, .014]], .010, 8), True, n2 + '_trim|dark')
    d['on'](c, M, O, o, d); M = d.get('M', M)
    # --- Arka lambalar ---
    d['arka'](c, M, O, o, d); M = d.get('M', M)
    d['ek'](c, M, O, o, d); M = d.get('M', M)
    a, M = split(M, lambda v: v[:, 1] - (y0 + .055)); c.add('trim|black', c.skin(thin(a)))
    # Alt, motor bölmesi
    c.add('trim|dark', rbox([(F0 + R0) / 2, y0 + .02, 0], [F0 - R0 - .20, .05, 1.2], .01, 1), False); c.add('trim|dark', rbox([(wb + F0) / 2, y0 + .20, 0], [F0 - wb - .25, .03, 1.2], .01, 1), False); c.add('trim|dark', rbox([wb + .10, (b + y0) / 2, 0], [.03, b - y0 - .12, 1.45], .01, 1), False); c.add('trim|dark', rbox([(wb + F0) / 2, b - .32, hw - .14], [F0 - wb - .25, .40, .02], .008, 1))
    for ax in (af, ar): c.add('trim|dark', tube([[ax, tr - .01, 0], [ax, tr - .01, hw - .2]], .045, 10)); c.add('trim|dark', lathe([(0, -.13), (.11, -.10), (.14, 0), (.11, .10), (0, .13)], [ax, tr - .01, .12], [1, 0, 0], 16), False)
    a = thin(M); c.add('body_paint', c.skin(a))
    if d.get('siyah'): # cam hizasından yukarısı parlak siyah: iki renkli lüks görünüş
        for k in ('body', 'doorr', 'doorl', 'rearr', 'rearl'):
            T = np.concatenate(c.parts.pop(k + '_paint')); u, ii = np.unique(T.reshape(-1, 6).round(6), axis=0, return_inverse=True); up, dn = split((u, ii.ravel().reshape(-1, 3)), lambda v: b + .026 - v[:, 1]); c.add(('' if k == 'body' else k + '_') + 'trim|piyano', up[0][up[1]], False); c.add(k + '_paint', dn[0][dn[1]], False)
    liner(c, 'trim|cloth', split(M, lambda v: np.maximum(b - .06 - v[:, 1], v[:, 0] - wb + .02))[0]); wheels(c, O); return c

def band(c, O, R, w, h, mat, th0=.03, bolts=0, f=None):
    """Çamurluk ağzını saran geniş parça."""
    for ax in (O['af'], O['ar']):
        th = np.linspace(th0, np.pi - th0, 34); P = c.on('z', ax + (R + w * .42) * np.cos(th), O['yw'] + (R + w * .42) * np.sin(th), c.lower); P[:, 2] = P[:, 2] * .3 + np.median(P[:, 2]) * .7
        c.add('trim|' + mat, c.sweep(P, w, h, False, n=[0, 0, 1.], sec=[(-1, -1.2), (-1, .55), (-.94, .85), (-.78, 1.0), (-.45, .95), (0, .80), (.5, .55), (.9, .25), (1, -.5)], sink=.008))
        for k in range(bolts): a = th0 + .15 + k * (np.pi - 2 * th0 - .3) / (bolts - 1); i = int(round((a - th0) / (np.pi - 2 * th0) * 33)); q = P[i] + [np.cos(a) * w * .22, np.sin(a) * w * .22, h * .66]; c.add('trim|dark', lathe([(.012, 0), (.011, .006), (0, .008)], q, [0, 0, 1], 8))

def kutu(c, n, x0, x1, y0, y1, z0, z1, r=.01, **k):
    if z0 == 0 and k.get('m', True): z0, k['m'] = -z1, False   # ortadan geçen parça tek kutudur, dikişi görünmez
    c.add(n, rbox([(x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2], [abs(x1 - x0), abs(y1 - y0), abs(z1 - z0)], r, 1), k.get('m', True), k.get('o'))
def hole(c, M, poly, r, sx, xmin, deep, rim='black', back='dark', mirror=True, sk=.003):
    """Yüzde delik: kenarı içeri döner, dibi koyu."""
    F = end_poly(poly, r, sx, xmin); a, M = split(M, F); a = thin(a); c.add('trim|' + rim, c.skirt(a, deep), mirror); c.add('trim|' + back, c.skin(a, -deep), mirror); return M, F.q
def yuvarlak(c, p, r, ring=None, n=32, derin=1.):
    """Yuvarlak far: çerçeve, parlak çanak, ampul siperi, kabarık yivli cam. ring: dıştaki ışık halkası."""
    X = [1, 0, 0]; L_ = lambda prof, m, k, n=n: c.add('lampr_' + m, lathe(prof, np.array(p) + [k, 0, 0], X, n), True, 'lampl_' + m)
    L_([(r + .016, -.03), (r + .016, .010), (r + .010, .016), (r + .002, .014), (r, .0)], 'trim|' + ('black' if ring else 'chrome'), 0)
    L_([(r, .0), (r * .9, -.030 * derin), (r * .6, -.050 * derin), (r * .25, -.058 * derin), (0, -.058 * derin)], 'lamp', 0); L_([(.026, -.055 * derin), (.028, -.020), (.022, -.012), (0, -.010)], 'trim|chrome', 0, 16)
    if ring: L_([(r - .002, .003), (r - .006, .010), (r - .018, .010), (r - .022, .003)], 'lamp', 0); L_([(r - .022, .004), (r - .030, .004), (r - .034, -.03)], 'trim|black', 0)
    L_([(r - .001, .006), (r * .8, .016), (r * .45, .024), (0, .027)], 'lens', 0)

def dikiz_halka(): pass

# ---------------------------------------------------------------- YABAN: seksenlerden kalma dağ arabası
def yaban():
    o = dict(af=1.345, ar=-1.315, tr=.385, arch=.455, hw=.875, tw=.235, belt=1.165, top=1.935, fx=2.085, rx=-2.255, y0=.43, hood=1.125, wb=1.01, wt=.70, fd=.985, rd=-.865, crease=.014, hz=.50, hump=.034, dis=.012)
    def on(c, M, O, o, d):
        F0, b = o['fx'], o['belt']; lo = c.lower
        M, q = hole(c, M, [(-.01, .775), (.525, .775), (.525, 1.015), (-.01, 1.015)], .012, 1, 1.7, .05)
        for y in np.linspace(.80, .99, 6): P = c.on('x', np.linspace(0, .518, 8), np.full(8, y), lo, d=-.016); c.add('trim|chrome', c.sweep(P, .016, .012, False, f=lo))
        for z in (.0, .26): p = c.on('x', np.array([z]), np.array([.895]), lo, d=-.022)[0]; c.add('trim|black', rbox(p, [.02, .22, .016], .003, 1), z > 0)
        q = Poly(sym([(0, .765), (.535, .765), (.535, 1.025), (0, 1.025)]), .02).path(.03); q = q[q[:, 0] >= -1e-6]; q = np.roll(q, -int(np.argmax(np.linalg.norm(q - np.roll(q, 1, 0), axis=1))), 0); P = c.on('x', q[:, 0], q[:, 1], lo); c.add('trim|chrome', c.sweep(P, .022, .010, False, f=lo))
        p = c.on('x', np.array([.0]), np.array([.897]), lo, d=.006)[0]; c.add('trim|chrome', lathe([(.052, -.02), (.052, .004), (.044, .008), (.040, .004), (0, .004)], p, [1, 0, 0], 24), False); c.add('trim|redp', lathe([(.038, .0045), (0, .0055)], p, [1, 0, 0], 20), False)
        p = c.on('x', np.array([.675]), np.array([.905]), lo)[0]; u = np.linspace(0, 2 * np.pi, 24, endpoint=False); M, q = hole(c, M, [(.675 + .104 * np.cos(a), .905 + .104 * np.sin(a)) for a in u], .004, 1, 1.7, .065); yuvarlak(c, p, .100)
        p = c.on('x', np.array([.675]), np.array([.752]), lo)[0]; c.add('trim|chrome', rbox(p, [.02, .058, .150], .006, 2)); c.add('trim2|orange', rbox(p + [.010, 0, .030], [.014, .042, .070], .006, 2)); c.add('trim2|white', rbox(p + [.010, 0, -.038], [.014, .042, .052], .006, 2))
        # Çelik tampon ve boynuzlar
        kutu(c, 'bumperf_trim|chrome', F0 + .035, F0 + .105, .545, .670, 0, .84, .016); kutu(c, 'bumperf_trim|black', F0 - .03, F0 + .05, .56, .655, 0, .70, .01); kutu(c, 'bumperf_trim|black', F0 - .22, F0 + .090, .553, .662, .835, .895, .02)
        for z in (.36,): kutu(c, 'bumperf_trim|rubber', F0 + .10, F0 + .135, .530, .735, z - .03, z + .03, .012)
        for z in (.60,): p = [F0 + .125, .745, z]; c.add('bumperf_trim|black', lathe([(0, -.05), (.05, -.045), (.068, -.01), (.070, .010), (.064, .012)], p, [1, 0, 0], 20)); c.add('lampr_lamp', lathe([(.064, .008), (.04, .014), (0, .017)], p, [1, 0, 0], 20), True, 'lampl_lamp'); c.add('bumperf_trim|black', tube([[F0 + .08, .66, z], [F0 + .09, .69, z]], .012, 6))
        kutu(c, 'trim|black', F0 - .30, F0 - .02, .43, .545, 0, .55, .02)
        # Kaput kenarında lastik mandal, çamurluk üstünde işaret lambası
        p = c.on('z', np.array([1.95]), np.array([.93]), lo)[0]; c.add('trim2|orange', rbox(p, [.085, .038, .014], .005, 2)); d['M'] = M
    def arka(c, M, O, o, d):
        R0 = o['rx']; lo = c.lower
        for y, m, h in ((.925, 'trim2|orange', .07), (.845, 'brake_trim2|red', .075), (.768, 'reverse_trim2|white', .06)): kutu(c, m, R0 - .018, R0 + .01, y - h / 2, y + h / 2, .760, .838, .006)
        kutu(c, 'trim|black', R0 - .008, R0 + .01, .722, .975, .748, .850, .006)
        kutu(c, 'bumperr_trim|chrome', R0 - .105, R0 - .040, .545, .665, .0, .84, .016); kutu(c, 'bumperr_trim|black', R0 - .06, R0 + .05, .56, .65, 0, .78, .01); kutu(c, 'bumperr_trim|black', R0 - .09, R0 + .26, .553, .657, .830, .885, .02)
        # Arkada yedek teker, kılıfı ve menteşeleri
        p = [R0 - .030, 1.075, -.04]; rr = .375; c.add('trim|rubber', lathe([(.16, .0), (rr - .06, .0), (rr - .015, .025), (rr, .07), (rr, .165), (rr - .02, .205), (rr - .07, .225), (.235, .225)], p, [-1, 0, 0], 40), False); c.add('trim|silver', lathe([(.240, .215), (.225, .190), (.15, .175), (.12, .195), (.07, .200), (.062, .215), (0, .218)], p, [-1, 0, 0], 32), False)
        for k in range(8): a = k * np.pi / 4; c.add('trim|dark', lathe([(.024, .0), (0, .001)], np.array(p) + [-.184, .185 * np.sin(a), .185 * np.cos(a)], [-1, 0, 0], 12), False)
        for k in range(5): a = k * 2 * np.pi / 5; c.add('trim|steel', lathe([(.011, .0), (.010, .012), (0, .014)], np.array(p) + [-.200, .092 * np.sin(a), .092 * np.cos(a)], [-1, 0, 0], 8), False)
        for y in (.80, 1.13): kutu(c, 'trim|black', R0 - .03, R0 + .005, y - .03, y + .03, -.80, -.60, .006, m=False)
        handle_ = [R0 - .02, 1.02, .55]; c.add('trim|black', rbox(handle_, [.03, .030, .13], .008, 2), False); c.add('trim|steel', tube([[-1.9, .40, -.55], [R0 - .08, .41, -.60]], .028, 12), False)
    def ek(c, M, O, o, d):
        b, t, R0, hw = o['belt'], o['top'], o['rx'], o['hw']; lo = c.lower; band(c, O, o['arch'], .075, .030, 'black', .02)
        for x0, x1 in ((-.77, .86),): kutu(c, 'trim|black', x0, x1, .405, .445, hw - .02, hw + .115, .012); kutu(c, 'trim|dark', x0 + .05, x1 - .05, .444, .449, hw + .01, hw + .10, .002)
        # Tavan sepeti
        z1, y = .60, t + .095; r = [[wt_ := .42, y, z1], [-1.95, y, z1]]; c.add('trim|black', tube([[.46, y, 0], [.46, y, z1 - .06], [.42, y, z1], [-1.95, y, z1], [-2.0, y, z1 - .06], [-2.0, y, 0]], .016, 8)); c.add('trim|black', tube([[.44, y - .055, 0], [.44, y - .055, z1 - .05], [.40, y - .055, z1], [-1.94, y - .055, z1], [-1.98, y - .055, z1 - .05], [-1.98, y - .055, 0]], .012, 8))
        for x in np.linspace(-1.8, .28, 9): kutu(c, 'trim|black', x - .03, x + .03, y - .062, y - .050, 0, z1, .003)
        for x in (.25, -.75, -1.75): c.add('trim|black', tube([[x, y, z1], [x, y - .06, z1], [x, t - .055, z1 + .045]], .014, 8))
        # Arkada merdiven
        for z in (.56, .76): c.add('trim|black', tube([[R0 - .05, .70, z], [R0 - .05, b + .1, z - .005], [R0 + .02, t - .05, z - .06], [R0 + .12, t + .04, z - .08]], .013, 8), False)
        for y in np.linspace(.80, t - .18, 6): c.add('trim|black', tube([[R0 - .05 + max(0, y - b - .1) * .11, y, .555 - max(0, y - b) * .08], [R0 - .05 + max(0, y - b - .1) * .11, y, .765 - max(0, y - b) * .08]], .011, 8), False)
        # Yağmur oluğu ve yan şerit
        P = np.stack([np.linspace(R0 + .12, o['wt'] - .06, 24)] * 1, 1)[:, 0]; Q = c.on('z', P, np.full(24, t - .052), c.green); c.add('trim|black', c.sweep(Q, .018, .012, False, f=c.green))
        for x0, x1 in ((.02, .955), (-.845, -.02)): pass
        # Takımlar
        kit4(c, O, o, d)
    return arazi(o, dict(on=on, arka=arka, ek=ek, mentese=1, cerceve='black', kulp='chrome', aynam='chrome'))

def kit4(c, O, o, d):
    """Modifiye takımı: tavan ışığı, ön koruma, şnorkel, paçalık."""
    b, t, F0, hw = o['belt'], o['top'], o['fx'], o['hw']; x = o['wt'] - .16; y = t + .045
    kutu(c, 'kitisik_trim|black', x - .035, x + .030, y - .035, y + .035, 0, .60, .012); kutu(c, 'kitisik_trim|black', x - .02, x + .02, t - .03, y, .50, .53, .004)
    for k in range(9): kutu(c, 'kitisik_lamp', x + .026, x + .034, y - .025, y + .025, .007 + k * .064, .064 + k * .064, .003)
    B = F0 + .17; h = o['hood'] - .03
    if not d.get('boru'):
        c.add('kitkoruma_trim|black', tube([[F0 - .05, .56, .40], [B, .60, .40], [B + .01, h - .05, .40], [B - .01, h, .37], [B - .01, h, 0]], .028, 12)); c.add('kitkoruma_trim|black', tube([[B, .80, 0], [B, .80, .52], [B - .07, .80, .74], [F0 - .12, .80, hw + .03]], .024, 10))
    p = c.on('z', np.array([F0 - .62]), np.array([b - .16]), c.lower)[0]; zz = float(p[2])
    c.add('kitsnorkel_trim|black', rbox([F0 - .62, b - .16, zz + .012], [.20, .11, .045], .012, 2), False); w = o['wb']; c.add('kitsnorkel_trim|black', tube([[F0 - .66, b - .15, zz + .035], [w + .12, b - .05, zz + .035], [w + .02, b + .05, zz + .02], [o['wt'] + .06, t - .05, hw - .075], [o['wt'] + .03, t + .10, hw - .08]], .034, 12), False); c.add('kitsnorkel_trim|black', rbox([o['wt'] + .045, t + .145, hw - .08], [.13, .10, .085], .02, 2), False)
    for ax in (o['af'], o['ar']): kutu(c, 'kitpaca_trim|redp', ax - o['arch'] - .05, ax - o['arch'] - .04, o['y0'] - .17, o['y0'] + .10, hw - .22, hw + .03, .004)

# ---------------------------------------------------------------- KARTALKAYA: lüks, geniş, yeni
def kartalkaya():
    o = dict(af=1.475, ar=-1.435, tr=.415, arch=.475, hw=.940, tw=.285, belt=1.205, top=1.900, fx=2.330, rx=-2.400, y0=.40, hood=1.190, wb=1.07, wt=.46, fd=.965, rd=-.900, crease=.010, hz=.62, hump=.022, flare=.042, dis=.035, rtilt=.24)
    def on(c, M, O, o, d):
        F0 = o['fx']; lo = c.lower
        M, q = hole(c, M, [(-.01, .845), (.560, .845), (.560, 1.090), (-.01, 1.110)], .02, 1, 1.7, .05)
        for k in range(12): z = .0 + k * .048; p = c.on('x', np.array([z]), np.array([.970]), lo, d=-.010)[0]; c.add('trim|chrome', rbox(p, [.035, .230, .014], .005, 2), z > 0)
        for y in (1.103, .843): P = c.on('x', np.linspace(0, .565, 10), np.full(10, y) - (np.linspace(0, .02, 10) if y > 1 else 0), lo); c.add('trim|chrome', c.sweep(P, .020, .012, False, f=lo))
        # Far: siyah yuva, iki merceğin çevresinde köşeli ışık çizgisi
        hl = [(.590, .860), (.845, .875), (.868, .905), (.868, 1.050), (.845, 1.078), (.590, 1.090)]; F = end_poly(hl, .016, 1, 1.6); a, M = split(M, F); a = thin(a); c.add('trim|black', c.skirt(a, .05)); c.add('trim|dark', c.skin(a, -.05)); c.add('lampr_lens', c.skin(a, -.002), True, 'lampl_lens')
        for z in (.662, .765): 
            p = c.on('x', np.array([z]), np.array([.975]), lo, d=-.042)[0]; c.add('lampr_trim|chrome', lathe([(.046, .0), (.046, .018), (.040, .022), (.036, .012)], p, [1, 0, 0], 24), True, 'lampl_trim|chrome'); c.add('lampr_lamp', lathe([(.038, .010), (.026, .024), (.012, .032), (0, .034)], p, [1, 0, 0], 20), True, 'lampl_lamp')
        for pts in ([(.605, .885), (.605, 1.070), (.700, 1.066)], [(.846, 1.050), (.846, .905), (.740, .893)]): u = np.concatenate([np.linspace(pts[i], pts[i + 1], 6)[(i > 0):] for i in range(2)]); P = c.on('x', u[:, 0], u[:, 1], lo, d=-.016); c.add('lampr_lamp', c.sweep(P, .015, .010, False, f=lo), True, 'lampl_lamp')
        p = c.on('z', np.array([F0 - .20]), np.array([1.035]), lo)[0]; c.add('trim2|orange', rbox(p, [.10, .018, .012], .004, 2))
        # Gövde renginde tampon; geniş ağız, altında metal koruma
        W = O['plan']
        def fb(x, y, z): a = np.abs(z); e = x - (F0 + .062 - .07 * (z / .9) ** 2 - .9 * np.maximum(a / .94 - .70, 0) ** 2); q = rmax(.05, a - (W(x) + .024), e); k = np.maximum(rmax(.022, q, np.abs(y - .600) - .195), np.maximum(-(q + .15), F0 - .33 - x)); return rmax(.010, k, -rmax(.02, np.abs(a) - .50, np.abs(y - .605) - .075, F0 - .02 - x))
        shape(c, 'bumperf_paint', fb, (F0 - .36, .38, -.0004), (F0 + .14, .83, 1.02), .0105); kutu(c, 'bumperf_trim|dark', F0 - .05, F0 + .015, .50, .70, 0, .55, .005)
        for y in (.560, .605, .650): kutu(c, 'bumperf_trim|black', F0 - .005, F0 + .022, y - .008, y + .008, 0, .52, .004)
        sk = lambda x, y, z: rmax(.010, fb(x, y, z) - .014, np.abs(y - .435) - .032, np.abs(z) - .62, F0 - .2 - x); shape(c, 'bumperf_trim|silver', sk, (F0 - .24, .38, -.0004), (F0 + .15, .49, .66), .009)
        p = [F0 + .030, .60, .70]; c.add('bumperf_trim|black', rbox([F0 - .008, .605, .70], [.06, .10, .22], .02, 2)); [c.add('lampr_lamp', rbox([F0 + .019, .605, z], [.012, .034, .034], .005, 2), True, 'lampl_lamp') for z in (.64, .69, .74)]; d['M'] = M
    def arka(c, M, O, o, d):
        R0 = o['rx']; lo = c.lower; W = O['plan']; r9 = ribs(1, .012, .18)
        F = end_poly([(.775, .83), (.895, .83), (.895, 1.20), (.775, 1.20)], .014, -1, -R0 - .2); a, M = split(M, F); a = thin(a); c.add('trim|black', c.skirt(a, .03)); c.add('trim|black', c.skin(a, -.03)); lens(c, 'trim2|smoke', (.780, .835, .890, 1.195), '-x', -.006, None, nx=10, ny=20)
        for n_, b_ in (('brake_trim2|red', (.782, 1.165, .888, 1.190)), ('brake_trim2|red', (.866, .90, .888, 1.165)), ('trim2|red', (.782, .90, .804, 1.165)), ('trim2|red', (.782, .84, .888, .892)), ('reverse_trim2|white', (.812, 1.05, .858, 1.15)), ('trim2|orange', (.812, .92, .858, 1.03))): lens(c, n_, b_, '-x', .003, r9, nx=8, ny=10, r=.005)
        P = c.on('-x', np.linspace(0, .765, 12), np.full(12, 1.150), lo); c.add('trim|chrome', c.sweep(P, .030, .010, False, f=lo)); P = c.on('-x', np.linspace(0, .765, 12), np.full(12, 1.118), lo); c.add('brake_trim2|red', c.sweep(P, .014, .006, False, f=lo))
        c.add('trim|black', rbox([R0 + .01, .92, 0], [.03, .15, .56], .012, 2), False)
        def rb(x, y, z): a = np.abs(z); q = rmax(.05, a - (W(x) + .018), (R0 - .095 + .05 * (z / .9) ** 2) - x); return np.maximum(rmax(.022, q, np.abs(y - .580) - .165), x - R0 - .30)
        shape(c, 'bumperr_paint', rb, (R0 - .14, .38, -.0004), (R0 + .34, .78, 1.02), .0105); sk = lambda x, y, z: rmax(.012, rb(x, y, z) - .012, np.abs(y - .455) - .050, np.abs(z) - .68, x - R0 - .15); shape(c, 'bumperr_trim|silver', sk, (R0 - .15, .38, -.0004), (R0 + .2, .53, .72), .009)
        for z in (.50, .62): c.add('bumperr_trim|chrome', tube([[R0 + .05, .455, z], [R0 - .125, .455, z]], .036, 16, False)); c.add('bumperr_trim|dark', lathe([(.033, 0), (0, .001)], [R0 - .10, .455, z], [-1, 0, 0], 14))
        kutu(c, 'bumperr_trim2|red', R0 - .105, R0 - .085, .655, .675, .55, .80, .004)
        def sp(x, y, z): a = np.abs(z); return rmax(.016, np.abs(y - (o['top'] - .012)) - .018, np.abs(x - (R0 + .215 + .02 * (z / .7) ** 2)) - .11, a - .66)
        shape(c, 'trim|piyano', sp, (R0 + .06, o['top'] - .06, -.0004), (R0 + .38, o['top'] + .04, .70), .009); kutu(c, 'brake_trim2|red', R0 + .097, R0 + .113, o['top'] - .022, o['top'] - .006, 0, .20, .003); d['M'] = M
    def ek(c, M, O, o, d):
        b, t, R0, hw = o['belt'], o['top'], o['rx'], o['hw']; lo = c.lower
        for zz, yy in ((.60, 0),): c.add('trim|silver', tube([[.34, t - .02, .625], [.24, t + .045, .618], [-1.95, t + .045, .618], [-2.10, t - .02, .622]], .017, 10)); [kutu(c, 'trim|silver', x - .04, x + .04, t - .03, t + .04, .608, .630, .006) for x in (-.55, -1.3)]
        for x0, x1 in ((-.84, .93),): kutu(c, 'trim|black', x0, x1, .345, .395, hw - .06, hw + .085, .016); kutu(c, 'trim|silver', x0 + .04, x1 - .04, .394, .400, hw - .02, hw + .07, .002)
        for x0, x1, g, h in ((.03, 1.02, 'doorr', 'doorl'), (-.80, -.03, 'rearr', 'rearl')): P = c.on('z', np.linspace(x0, x1, 10), np.full(10, .600), lo); c.add(g + '_trim|black', c.sweep(P, .085, .014, False, f=lo), True, h + '_trim|black'); P = c.on('z', np.linspace(x0, x1, 10), np.full(10, .600), lo, d=.013); c.add(g + '_trim|chrome', c.sweep(P, .012, .004, False, f=lo), True, h + '_trim|chrome')
        # Çamurlukta hava çıkışı
        p = c.on('z', np.array([1.13]), np.array([.90]), lo)[0]; c.add('trim|chrome', rbox(p, [.075, .20, .014], .006, 2)); [c.add('trim|dark', rbox(p + [0, k * .045, .0065], [.055, .026, .006], .003, 1)) for k in (-1.5, -.5, .5, 1.5)]
        kit4(c, O, o, d)
    return arazi(o, dict(on=on, arka=arka, ek=ek, siyah=1, cerceve='chrome', kulp='chrome', aynam='piyano'))

# ---------------------------------------------------------------- ZİRVE: keşif arabası, satılmaz kazanılır
def zirve():
    o = dict(af=1.465, ar=-1.425, tr=.475, arch=.545, hw=.925, tw=.305, belt=1.365, top=2.115, fx=2.165, rx=-2.405, y0=.600, hood=1.335, wb=1.06, wt=.74, fd=1.005, rd=-.905, crease=.012, hz=.56, hump=.040, dis=.075)
    def on(c, M, O, o, d):
        F0 = o['fx']; lo = c.lower
        M, q = hole(c, M, [(-.01, .955), (.800, .955), (.835, .985), (.835, 1.195), (.800, 1.225), (-.01, 1.225)], .02, 1, 1.6, .045, 'black', 'black')
        # Petek ızgara, üç turuncu işaret lambası
        for i in range(10):
            for j in range(5):
                z = i * .052 + (j % 2) * .026; y = .995 + j * .045
                if z < .50: p = c.on('x', np.array([z]), np.array([y]), lo, d=-.030)[0]; c.add('trim|dark', lathe([(.022, .012), (.020, .001), (0, .0)], p, [1, 0, 0], 6), z > 0); c.add('trim|black', lathe([(.0295, .0), (.0295, .014), (.0225, .014), (.0215, .002)], p, [1, 0, 0], 6), z > 0)
        for z in (.0, .17, .34): p = c.on('x', np.array([z]), np.array([1.246]), lo)[0]; c.add('trim2|orange', rbox(p, [.016, .016, .070], .005, 2), z > 0)
        p = c.on('x', np.array([.680]), np.array([1.090]), lo, d=-.012)[0]; yuvarlak(c, p, .112, True, derin=.5)
        for dz in (.0,): kutu(c, 'lampr_lamp', p[0] - .002, p[0] + .010, p[1] - .006, p[1] + .006, p[2] - .085, p[2] + .085, .004, o='lampl_lamp')
        # Çelik tampon, vinç, koruma borusu, sis farı
        def fb(x, y, z): a = np.abs(z); return rmax(.014, x - (F0 + .215 - 1.05 * np.maximum(a - .50, 0)), a - .945, np.abs(y - .775 - .25 * np.maximum(a - .55, 0)) - .125, F0 - .17 - x)
        shape(c, 'bumperf_trim|black', lambda x, y, z: rmax(.008, fb(x, y, z), -rmax(.012, np.abs(z) - .30, np.abs(y - .80) - .065, F0 + .06 - x)), (F0 - .2, .6, -.0004), (F0 + .25, 1.0, .98), .0105)
        c.add('bumperf_trim|steel', tube([[F0 + .135, .80, 0], [F0 + .135, .80, .20]], .050, 18)); c.add('bumperf_trim|dark', tube([[F0 + .135, .80, .20], [F0 + .135, .80, .29]], .058, 14)); kutu(c, 'bumperf_trim|dark', F0 + .06, F0 + .07, .74, .86, 0, .30, .002); [c.add('bumperf_trim|silver', lathe([(.048, -.004), (.0535, 0), (.048, .004)], [F0 + .135, .80, z], [0, 0, 1], 18)) for z in np.arange(.012, .19, .016)]
        kutu(c, 'bumperf_trim|silver', F0 + .205, F0 + .225, .775, .825, 0, .12, .006, m=True); c.add('bumperf_trim|redp', tube([[F0 + .225, .80, -.02], [F0 + .29, .80, -.03], [F0 + .30, .775, -.005], [F0 + .285, .75, .02]], .012, 8), False)
        for z in (.50,): c.add('bumperf_trim|orange' if 0 else 'bumperf_trim|redp', tube([[F0 + .19, .72, z - .035], [F0 + .285, .72, z - .035], [F0 + .315, .72, z], [F0 + .285, .72, z + .035], [F0 + .19, .72, z + .035]], .014, 8))
        h = 1.315; c.add('bumperf_trim|black', tube([[F0 + .12, .88, .44], [F0 + .15, .98, .44], [F0 + .145, h - .06, .41], [F0 + .13, h, .34], [F0 + .13, h, 0]], .027, 12))
        for z in (.15,): p = [F0 + .160, 1.235, z]; c.add('bumperf_trim|black', lathe([(0, -.06), (.060, -.05), (.083, -.01), (.085, .012), (.078, .014)], p, [1, 0, 0], 22)); c.add('lampr_lamp', lathe([(.078, .010), (.05, .018), (0, .021)], p, [1, 0, 0], 22), True, 'lampl_lamp')
        for z in (.70,): kutu(c, 'bumperf_trim|dark', F0 + .0, F0 + .01, .78, .87, z - .09, z + .09, .003); p = [F0 + .005, .825, .70]; c.add('lampr_lamp', rbox([F0 + .008, .825, z], [.02, .045, .12], .006, 2), True, 'lampl_lamp')
        kutu(c, 'bumperf_trim|silver', F0 - .28, F0 + .12, .610, .622, 0, .46, .004); d['M'] = M
    def arka(c, M, O, o, d):
        R0 = o['rx']; lo = c.lower
        for y, m, r in ((1.235, 'brake_trim2|red', .046), (1.125, 'trim2|orange', .046), (1.020, 'reverse_trim2|white', .036)): p = c.on('-x', np.array([.815]), np.array([y]), lo)[0]; c.add('trim|black', lathe([(r + .012, -.01), (r + .012, .008), (r + .004, .014), (r, .008)], p, [-1, 0, 0], 22)); c.add(m, lathe([(r + .001, .006), (r * .7, .016), (0, .019)], p, [-1, 0, 0], 20))
        def rb(x, y, z): a = np.abs(z); return rmax(.014, (R0 - .15 + .6 * np.maximum(a - .60, 0)) - x, a - .945, np.abs(y - .765) - .100, x - R0 - .25)
        shape(c, 'bumperr_trim|black', rb, (R0 - .2, .6, -.0004), (R0 + .3, .92, .98), .0105); kutu(c, 'bumperr_trim|dark', R0 - .14, R0 + .0, .862, .868, 0, .62, .002)
        for z in (.55,): c.add('bumperr_trim|redp', tube([[R0 - .13, .72, z - .035], [R0 - .215, .72, z - .035], [R0 - .245, .72, z], [R0 - .215, .72, z + .035], [R0 - .13, .72, z + .035]], .014, 8))
        kutu(c, 'bumperr_trim|silver', R0 - .24, R0 - .13, .615, .675, -.03, .03, .006, m=False)
        # Yedek teker (diş diş) ve iki bidon
        p = [R0 - .035, 1.245, -.22]; rr = .455; c.add('trim|rubber', lathe([(.18, .0), (rr - .07, .0), (rr - .02, .03), (rr, .08), (rr, .215), (rr - .02, .265), (rr - .08, .285), (.265, .285)], p, [-1, 0, 0], 44), False)
        for k in range(28): a = k * 2 * np.pi / 28; u = np.array([0, np.sin(a), np.cos(a)]); w_ = np.cross([1, 0, 0], u); RM = np.stack([np.array([1, 0, 0.]), u, w_], 1); c.add('trim|rubber', rbox(np.array(p) + u * (rr + .002) + [-.095 if k % 2 else -.205, 0, 0], [.105, .030, .060], .006, 1, R=RM), False)
        c.add('trim|dark', lathe([(.270, .275), (.255, .235), (.17, .215), (.13, .235), (.07, .24), (.062, .255), (0, .258)], p, [-1, 0, 0], 32), False)
        for k in range(6): a = k * np.pi / 3; u = np.array([0, np.sin(a), np.cos(a)]); w_ = np.cross([1, 0, 0], u); RM = np.stack([np.array([1, 0, 0.]), u, w_], 1); c.add('trim|silver', rbox(np.array(p) + u * .165 + [-.236, 0, 0], [.022, .16, .042], .006, 1, R=RM), False); c.add('trim|steel', lathe([(.011, .0), (.010, .012), (0, .014)], np.array(p) + u * .10 + [-.240, 0, 0], [-1, 0, 0], 8), False)
        kutu(c, 'trim|dark', R0 - .20, R0 - .02, .895, .925, .36, .74, .004, m=False)
        for z in (.455, .645): kutu(c, 'trim|redp' if z > .5 else 'trim|silver', R0 - .195, R0 - .035, .925, 1.365, z - .082, z + .082, .022, m=False); c.add('trim|black', tube([[R0 - .15, 1.365, z - .035], [R0 - .15, 1.40, z - .03], [R0 - .08, 1.40, z + .03], [R0 - .08, 1.365, z + .035]], .010, 6), False); kutu(c, 'trim|black', R0 - .202, R0 - .030, 1.12, 1.15, z - .088, z + .088, .003, m=False)
    def ek(c, M, O, o, d):
        b, t, R0, hw = o['belt'], o['top'], o['rx'], o['hw']; lo = c.lower; band(c, O, o['arch'], .150, .085, 'black', .27, 9)
        for x0, x1 in ((-.80, .83),): c.add('trim|black', tube([[x0, .60, hw - .1], [x0 + .1, .555, hw + .055], [x1 - .1, .555, hw + .055], [x1, .60, hw - .1]], .034, 12)); kutu(c, 'trim|black', x0 + .15, x1 - .15, .565, .590, hw - .05, hw + .04, .006)
        # Keşif sepeti: ızgara, kutu, katlı çadır, kum rampası
        z1, y = .675, t + .085; c.add('trim|black', tube([[.52, y + .05, 0], [.52, y + .05, z1 - .06], [.47, y + .05, z1], [-2.10, y + .05, z1], [-2.16, y + .05, z1 - .06], [-2.16, y + .05, 0]], .019, 10))
        for x in np.linspace(-2.05, .42, 12): kutu(c, 'trim|black', x - .035, x + .035, y - .012, y + .004, 0, z1, .003)
        for x in (.40, -.42, -1.24, -2.06): kutu(c, 'trim|black', x - .025, x + .025, t - .07, y + .05, z1 - .012, z1 + .012, .004)
        kutu(c, 'trim|dark', -1.98, -.72, y + .005, y + .205, -.60, .28, .035, m=False); kutu(c, 'trim|black', -1.985, -.715, y + .095, y + .115, -.605, .285, .004, m=False)
        for x in (-1.70, -1.00): kutu(c, 'trim|redp', x - .018, x + .018, y + .004, y + .210, -.604, .284, .004, m=False)
        kutu(c, 'trim|silver', -.60, -.05, y + .005, y + .165, -.56, .12, .018, m=False); [kutu(c, 'trim|dark', -.045, -.040, y + .09, y + .125, z, z + .07, .002, m=False) for z in (-.46, -.05)]
        for k in range(2): kutu(c, 'trim2|orange', -1.75 + .0, -.35, t - .075 + .0, t + .125, z1 + .024 + k * .022, z1 + .040 + k * .022, .006, m=False)
        for k in range(9): kutu(c, 'trim|dark', -1.68 + k * .15, -1.60 + k * .15, t - .03, t + .08, z1 + .060, z1 + .065, .001, m=False)
        # Merdiven (solda), yan zırh, şnorkel fabrikadan
        for z in (-.66, -.84): c.add('trim|black', tube([[R0 - .03, b + .02, z + .0], [R0 + .01, t - .05, z + .05], [R0 + .10, t + .08, z + .07]], .013, 8), False)
        for y in (1.55, 1.75, 1.95): c.add('trim|black', tube([[R0 - .02 + (y - b) * .05, y, -.66 + (y - b) * .07], [R0 - .02 + (y - b) * .05, y, -.84 + (y - b) * .07]], .011, 8), False)
        P = np.linspace(R0 + .12, o['wt'] - .06, 24); Q = c.on('z', P, np.full(24, t - .052), c.green); c.add('trim|black', c.sweep(Q, .018, .012, False, f=c.green))
        for x0, x1, g, h in ((.03, .975, 'doorr', 'doorl'), (-.78, -.03, 'rearr', 'rearl')): P = c.on('z', np.linspace(x0, x1, 10), np.full(10, .765), lo); c.add(g + '_trim|black', c.sweep(P, .145, .016, False, f=lo), True, h + '_trim|black')
        # Ön camın üstünde ışık çubuğu hep takılıdır
        x, yy = o['wt'] - .14, t + .050; kutu(c, 'trim|black', x - .035, x + .030, yy - .035, yy + .035, 0, .62, .012); [kutu(c, 'lampr_lamp', x + .026, x + .034, yy - .024, yy + .024, .007 + k * .067, .066 + k * .067, .003, o='lampl_lamp') for k in range(9)]
        p = c.on('y', np.array([1.55]), np.array([.28]), lo)[0]; c.add('hood_trim|black', rbox(p + [0, .006, 0], [.42, .022, .20], .008, 2)); [c.add('hood_trim|dark', rbox(p + [-.15 + k * .075, .018, 0], [.030, .006, .16], .002, 1)) for k in range(5)]
        kit4(c, O, o, dict(d, boru=1)); F0 = o['fx']
        # Ön koruma takımı: fabrika borusunun yanlarına far kafesi
        k = 'kitkoruma_trim|black'; c.add(k, tube([[F0 + .13, 1.300, .36], [F0 + .13, 1.300, .76], [F0 + .09, 1.265, .84], [F0 + .03, 1.10, .885], [F0 + .05, .93, .86], [F0 + .09, .885, .80], [F0 + .13, .885, .46]], .024, 12))
        for y in (1.02, 1.16): c.add(k, tube([[F0 + .135, y, .44], [F0 + .12, y, .76], [F0 + .04, y, .880]], .012, 8))
        for z in (.57, .70): c.add(k, tube([[F0 + .135, .885, z], [F0 + .145, 1.09, z], [F0 + .135, 1.300, z]], .010, 8))
    return arazi(o, dict(on=on, arka=arka, ek=ek, mentese=1, cerceve='black', kulp='black', aynam='black'))

if __name__ == '__main__':
    for n in sys.argv[2:]: globals()[n]().save(f'{sys.argv[1]}/{n}.npz')
