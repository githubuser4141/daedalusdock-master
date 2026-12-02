# Per-material least-squares fit of ballistic_armor.dm constants, thickness tiers held at real millimetres.
# Resistance = coeff x quality x mm^thickness_exponent. Usage: python fit.py [out.json]
import math, sys, json, numpy as np
from scipy.optimize import minimize
from targets import T, MATS, Q, TIERS, R
KAPPA = 0.6
MM = {'leather': [6.5, 12, 18, 26, 80], 'fiber': [4, 8, 12, 18, 30], 'mild': [2, 4, 8, 14, 30],
      'bsteel': [3, 6.5, 10, 25, 40], 'comp': [8, 12, 20, 45, 55]}
def power(r, a, H, b):
    E, v, m, w, h = R[r]
    return 100 * (m*v*v/w)**KAPPA * v**a * min(1, h/H)**b
def mat_loss(mat, a, H, b, tt, g, d, logc, e, rows=None):
    L = 0
    for m_, tier, r, kind, lo, hi, w in T:
        if m_ != mat: continue
        E = R[r][0]; P = power(r, a, H, b); Rr = math.exp(logc)*Q[mat]*MM[mat][TIERS.index(tier)]**e; z = math.log(P/Rr)
        err = 0
        if kind=='S': err += max(0, z+0.15)**2
        elif kind=='P': err += max(0, 0.15-z)**2
        else: err += max(0, abs(z)-0.25)**2
        val=None
        if lo is not None:
            if kind=='P':
                val = math.exp(-z*d); err += 4*(max(0,lo-val)**2 + max(0,val-hi)**2)
            else:
                val = E*tt*min(1, P/Rr)**g; lv=math.log(max(val,.1))
                err += max(0, math.log(max(lo,.5))-lv)**2 + max(0, lv-math.log(hi))**2
        L += w*err
        if rows is not None: rows.append((tier, r, kind, round(P/Rr,2), None if val is None else round(val,1), lo, hi, round(err,3)))
    return L
BOUNDS = [(-1.2,3), (0.5,2.6), (0,4), (0.05,0.9), (0.2,3), (1,4), (-12,6), (0.5,3)]
def solve(mat):
    best=None; rng=np.random.default_rng(0)
    for trial in range(30):
        x=np.array([rng.uniform(*bd) for bd in BOUNDS])
        res=minimize(lambda x: mat_loss(mat,*x), x, method='Powell', bounds=BOUNDS, options={'maxiter':20000,'xtol':1e-5,'ftol':1e-9})
        if best is None or res.fun<best.fun: best=res
    return best
if __name__ == '__main__':
  res={}
  for m in MATS:
      x=solve(m).x; rows=[]; L=mat_loss(m,*x,rows=rows)
      a,H,b,tt,g,d,logc,e=x
      res[m]=dict(a=a,H=H,b=b,t=tt,g=g,d=d,coeff=math.exp(logc),e=e,mm=MM[m])
      print(f"== {m} loss {L:.3f} a={a:.2f} H={H:.2f} b={b:.2f} t={tt:.2f} g={g:.2f} d={d:.2f} coeff={math.exp(logc):.4g} e={e:.2f}")
      for r in rows:
          if r[-1]>0.003: print('   MISS',r)
  json.dump(res,open(sys.argv[1] if len(sys.argv)>1 else 'fit.json','w'),indent=1)
