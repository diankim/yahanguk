import math, json, sys
W, H = 24, 26
m = [[0]*W for _ in range(H)]
def tear(cx, top, base, w):
    for y in range(top, base + 1):
        t = (y - top) / max(1, base - top); hw = w * (t ** .75)
        for x in range(W):
            if abs(x + .5 - cx) <= hw: m[y][x] = 1
tear(12.5, 0, 13, 5.2); tear(8.2, 3, 13, 4); tear(17, 4, 13, 3.6); tear(5.2, 8, 14, 2.6); tear(19.6, 9, 14, 2.4)
for y in range(11, 19):
    for x in range(W):
        if ((x + .5 - 12.2) / 9.2) ** 2 + ((y + .5 - 12.5) / 6.2) ** 2 <= 1: m[y][x] = 1
INF = 99; d = [[0 if not m[y][x] else INF for x in range(W)] for y in range(H)]
for _ in range(12):
    for y in range(H):
        for x in range(W):
            if not m[y][x]: continue
            best = INF
            for dx, dy in ((1,0),(-1,0),(0,1),(0,-1)):
                X, Y = x+dx, y+dy
                v = 0 if X < 0 or Y < 0 or X >= W or Y >= H else d[Y][X]
                best = min(best, v + 1)
            d[y][x] = min(d[y][x], best)
g = [['.']*W for _ in range(H)]
for y in range(H):
    for x in range(W):
        if m[y][x]:
            k = d[y][x]; up = y < 9
            g[y][x] = '1' if k == 1 else '2' if k == 2 or (up and k == 3) else '3' if k <= 3 or (up and k == 4) else '4' if k <= 5 else '5'
for y in range(16, 24):
    for x in range(W):
        e = ((x + .5 - 12) / 10.6) ** 2 + ((y + .5 - 20.6) / 3.6) ** 2
        s = ((x + .5 - 12) / 11.8) ** 2 + ((y + .5 - 22) / 3.6) ** 2
        if g[y][x] != '.' and y < 19: continue
        if e <= 1: g[y][x] = '6' if e > .72 else ('8' if (x + y) % 5 == 0 else '7')
        elif s <= 1: g[y][x] = 'a' if (x * 3 + y) % 4 == 0 else '9'
for y in range(24, H):
    for x in range(W):
        s = ((x + .5 - 12) / 11.8) ** 2 + ((y + .5 - 22) / 3.6) ** 2
        if s <= 1: g[y][x] = '9'
rows = [''.join(r) for r in g]
S = 2; big = ''.join(''.join(c * S for c in r) * 1 for r in rows for _ in range(S))
pal = ['#000000', '#8a2a14', '#e04a1c', '#ffa028', '#ffd84a', '#fff45a', '#5a3620', '#a8744a', '#d8b088', '#7c7a82', '#b8b6bc']
print('\n'.join(rows), file=sys.stderr)
print('SHELTER.b_fire = { name: \'큰 모닥불\', W: 2, D: 2, glow: true, spr: ' + json.dumps({'w': W * S, 'h': H * S, 'pal': pal, 'front': big}, ensure_ascii=False) + ' };')
