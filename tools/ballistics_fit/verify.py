# Holds the in-game 50-shot results (unit test ms13_ballistics_verify -> data/ballistics_verify.json) against the
# spec's section 5 cells (targets.py) and the section 4 unarmored column. Exits 1 if any stop/penetrate cell is wrong.
import json, sys
from targets import T

STOP_MAX, PEN_MIN = 0.25, 0.75  # a stop cell may let 1 in 4 through on variance; a pen cell may lose 1 in 4
# Section 4 unarmored outcomes: key -> {stat: (lo, hi)}; dealt = mean body damage, exit = mean energy left on overpens.
SEVERE, HI_SEV, LETHAL = (38, 52), (24, 52), (72, 999)
BODY = {
 **{k: {'exit': (8, 16)} for k in ['22', '9junk', '9mm', '45junk', '45']},
 '44': {'dealt': SEVERE, 'overpen': (0.75, 1)},
 '308': {'dealt': HI_SEV, 'overpen': (0.5, 1)}, '4570': {'dealt': HI_SEV, 'overpen': (0.5, 1)},
 'mag': {'dealt': SEVERE}, 'magap': {'dealt': SEVERE},
 '50': {'dealt': SEVERE, 'overpen': (0.9, 1)}, '50ap': {'dealt': SEVERE, 'overpen': (0.9, 1)},
 'ac': {'dealt': LETHAL}, 'acweak': {'dealt': LETHAL},
}

def within(value, band):
    return band[0] <= value <= band[1]

data = json.load(open(sys.argv[1] if len(sys.argv) > 1 else '../../data/ballistics_verify.json'))
wrong, off = [], []
for mat, tier, r, kind, lo, hi, _ in T:
    c = data['armor']['%s %s %s' % (mat, tier, r)]
    pen, blow, lost = c['pen'], c['blow'], c['lost']
    line = '%-8s %-4s %-6s %s  pen %3d%%  blow %-20s lost %s' % (mat, tier, r, kind, pen * 100, blow, lost)
    if (kind == 'S' and pen > STOP_MAX) or (kind == 'P' and pen < PEN_MIN):
        wrong.append(line)
    elif lo is not None:
        stat = lost if kind == 'P' else blow
        if stat and not within(stat[0], (lo, hi)):
            off.append(line + '  wants %s-%s' % (lo, hi))
for k, checks in BODY.items():
    b = data['body'][k]
    for stat, band in checks.items():
        v = b[stat][0] if isinstance(b[stat], list) else b[stat]
        if b[stat] is not None and not within(v, band):
            off.append('body %-6s %s %s wants %s-%s  (%s)' % (k, stat, v, band[0], band[1], b))
if data['body']['556']['overpen'] >= data['body']['308']['overpen']:
    off.append('body 5.56 overpenetrates as often as the .308 or more')

print('Wrong outcome (%d of %d cells):' % (len(wrong), len(T)), *wrong, sep='\n  ')
print('Outside band (%d):' % len(off), *off, sep='\n  ')
print('Bare chest, %d shots each:' % data['shots'])
for k, b in data['body'].items():
    print('  %-6s dealt %-22s overpen %3d%%  exit %s' % (k, b['dealt'], b['overpen'] * 100, b['exit']))
sys.exit(1 if wrong else 0)
