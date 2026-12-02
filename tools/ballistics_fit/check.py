# Mirrors ballistic_armor.dm's material constants; every section 5 cell must land on the right side.
# Resistance = coeff x quality x mm^thickness_exponent.
from targets import R, T, TIERS
Q = {'leather': 4, 'fiber': 9, 'mild': 13, 'bsteel': 25, 'comp': 32}
# velocity_exponent, hardness, softness_exponent, blunt_transfer, blunt_exponent, loss_exponent, coeff, thickness_exponent, tier mm
M = {
'leather': (0.14, 0.67, 4, 0.24, 0.86, 1.0, 0.511, 1.04, [6.5, 12, 18, 26, 80]),
'fiber':   (1.29, 0.75, 4, 0.41, 0.30, 4, 8.18, 0.75, [4, 8, 12, 18, 30]),
'mild':    (-0.63, 2.25, 0.65, 0.18, 1.36, 1.74, 1.587, 0.89, [2, 4, 8, 14, 30]),
'bsteel':  (-1.2, 2.25, 2.48, 0.37, 1.19, 4, 0.0853, 1.45, [3, 6.5, 10, 25, 40]),
'comp':    (-0.97, 1.98, 2.32, 0.35, 0.60, 4, 0.0703, 1.36, [8, 12, 20, 45, 55]),
}
def res(mat, tier, r):
    E, v, m, w, h = R[r]; a, H, b, t, g, d, c, e, mm = M[mat]
    P = 100*(m*v*v/w)**0.6 * v**a * min(1, h/H)**b; Rr = c*Q[mat]*mm[TIERS.index(tier)]**e
    if P >= Rr: return 'PEN', round(P/Rr, 2), 'f=%.2f' % ((Rr/P)**d)
    return 'STOP', round(P/Rr, 2), 'blunt=%.1f' % (E*t*(P/Rr)**g)
if __name__ == '__main__':
    bad = 0
    for mat, tier, r, kind, lo, hi, w in T:
        o = res(mat, tier, r)
        if kind != 'B' and (kind == 'S') != (o[0] == 'STOP'):
            bad += 1; print('WRONG', mat, tier, r, kind, o)
    print('wrong outcome cells:', bad, 'of', len(T))
    for c in [('bsteel','ext','50ap'), ('bsteel','ext','acweak'), ('comp','vh','50ap'), ('comp','ext','50ap'), ('comp','ext','acweak')]:
        print(c, res(*c))
