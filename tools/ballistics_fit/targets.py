# Reference rounds and docs/BALLISTICS_SPEC.md section 5 cells, encoded for fit.py and check.py.

# name: E, v, m, w, h
R = {
 '22':     (25, 1.1, 0.25, 0.95, 0.7),
 '9junk':  (35, 1.0, 0.8, 1.2, 0.8),
 '9mm':    (40, 1.1, 0.85, 1.2, 0.9),
 '45junk': (40, 0.85, 1.5, 1.3, 0.75),
 '45':     (45, 0.9, 1.5, 1.3, 0.8),
 'hs':     (35, 2.0, 0.3, 1.0, 1.1),
 '44':     (60, 1.25, 1.75, 1.3, 0.9),
 '556':    (50, 2.0, 0.8, 1.0, 1.1),
 '556ap':  (50, 2.0, 0.8, 1.0, 1.7),
 '308':    (80, 1.67, 2.3, 1.15, 1.0),
 '308ap':  (80, 1.67, 2.3, 1.15, 1.7),
 '4570':   (80, 1.43, 2.0, 1.3, 0.9),
 'mag':    (110, 1.85, 2.9, 1.15, 1.1),
 'maglow': (100, 1.5, 2.9, 1.15, 1.1),
 'magap':  (110, 1.85, 2.9, 1.15, 1.7),
 '50':     (150, 1.67, 11.5, 1.5, 1.2),
 '50ap':   (150, 1.67, 11.5, 1.5, 2.2),
 'ac':     (240, 2.5, 25, 2.0, 2.5),
 'acweak': (240, 2.0, 25, 2.0, 2.5),
}
G = {
 'pistol': ['22','9junk','9mm','45junk','45'], 'stdpistol': ['9mm','45'], 'junk': ['9junk','45junk'],
 'magnum': ['44'], 'hs': ['hs'], 'rifle': ['556','308','4570'], 'aprifle': ['556ap','308ap'],
 'mag': ['mag'], 'maglow': ['maglow'], 'magap': ['magap'], '50': ['50'], '50ap': ['50ap'], 'ac': ['ac'], 'acweak': ['acweak'],
}
for k in R: G.setdefault(k, [k])
ALL = list(R)

TIERS = ['low','med','high','vh','ext']
Q = {'leather': 4, 'fiber': 9, 'mild': 13, 'bsteel': 25, 'comp': 32}
LEATHER_MM = [6.5, 12, 18, 26, 80]

# targets: (material, tier, group, kind, extra)  kind: S stop / P pen / B border; extra: ('f',lo,hi) or ('blunt',lo,hi)
T = []
def t(mat, tier, groups, kind, lo=None, hi=None, w=1.0):
    for g in groups.split():
        for r in G[g]:
            T.append((mat, tier, r, kind, lo, hi, w))
# Leather
t('leather','low','pistol magnum hs rifle aprifle mag magap 50 50ap','P',0,0.25)
t('leather','med','pistol rifle','P',0.1,0.5); t('leather','med','mag magap 50','P',0,0.25)
t('leather','high','stdpistol rifle','P',0.15,0.55); t('leather','high','mag magap 50','P',0,0.3)
t('leather','vh','22','S'); t('leather','vh','junk','B',6,22); t('leather','vh','magnum 308 4570 mag 50','P'); t('leather','vh','556','P',0.35,0.7)
t('leather','ext','pistol','S',1,12); t('leather','ext','magnum','S',1,12,0.5); t('leather','ext','556','B',6,12); t('leather','ext','308 4570 mag magap 50','P')
# Mild steel
t('mild','low','22','B'); t('mild','low','junk','P',0.4,0.7); t('mild','low','magnum rifle mag 50','P',0,0.3); t('mild','low','9mm','P',0.2,0.6)
t('mild','med','stdpistol','S',0,12); t('mild','med','magnum','P',0.25,0.55); t('mild','med','rifle aprifle','P')
t('mild','high','pistol','S',0,12); t('mild','high','magnum','S',6,22); t('mild','high','556 308','S',6,22); t('mild','high','mag','B',14,22); t('mild','high','magap 50','P')
t('mild','vh','aprifle magap','S'); t('mild','vh','50','P',0.25,0.55)
t('mild','ext','magap','S',1,5); t('mild','ext','50','S'); t('mild','ext','50ap','P')
# Ballistic steel
t('bsteel','low','stdpistol','S',0,12); t('bsteel','low','magnum','B',14,22); t('bsteel','low','rifle','P')
t('bsteel','med','pistol magnum','S',0,22); t('bsteel','med','556 308','S',6,22); t('bsteel','med','mag','S',14,36)
t('bsteel','high','pistol rifle mag maglow','S'); t('bsteel','high','556ap','B')
t('bsteel','vh','rifle aprifle mag magap','S'); t('bsteel','vh','50','S',14,36)
t('bsteel','ext','aprifle magap','S',0,5); t('bsteel','ext','50ap','B',14,36,4); t('bsteel','ext','acweak','B',72,130,4)
# Composite
t('comp','low','stdpistol','S',6,22); t('comp','low','magnum','S',14,36); t('comp','low','556 308','S',14,36); t('comp','low','mag','B',24,52); t('comp','low','aprifle magap','P')
t('comp','med','stdpistol','S',6,12); t('comp','med','magnum','S',6,22); t('comp','med','556 308','S',6,22); t('comp','med','mag','S',14,36); t('comp','med','aprifle magap','P')
t('comp','high','aprifle mag maglow','S'); t('comp','high','50','S',38,52)
t('comp','vh','50ap','S',38,52); t('comp','vh','ac','P')
t('comp','ext','50ap','B',24,36,4); t('comp','ext','acweak','B',72,130,4)
# Fibers
t('fiber','low','stdpistol','S',14,22); t('fiber','low','magnum','S',24,36); t('fiber','low','hs rifle mag','P')
t('fiber','med','stdpistol magnum','S',6,36); t('fiber','med','hs','B'); t('fiber','med','rifle','P'); t('fiber','med','maglow','B',38,52,0.5)
t('fiber','high','stdpistol magnum','S',6,22); t('fiber','high','hs','S'); t('fiber','high','maglow','B',24,52,0.5)
t('fiber','vh','stdpistol magnum','S',1,22); t('fiber','vh','hs','S',6,12); t('fiber','vh','556','B',None,None,0.5); t('fiber','vh','maglow','S',14,36)
t('fiber','ext','stdpistol magnum rifle','S'); t('fiber','ext','mag','S',24,36); t('fiber','ext','50','B',72,130)

MATS = ['leather','fiber','mild','bsteel','comp']
