W=4
def rc(c): c-=101; return divmod(c,W)
def dist(a,b): (r1,c1),(r2,c2)=rc(a),rc(b); return abs(r1-r2)+abs(c1-c2)
back=[102,103,106,107]; gates=[104,108]; GE=3
def gate(r): return gates[(r//GE)%2]
def feasible(presses, R, W0):
  # presses: list of (cell, due offset from W0); entry round e lands at 101
  last_cell, last_t = presses[-1][0], W0+presses[-1][1]
  for e in range(W0-3, W0+presses[0][1]+1):
    pos,t=101,e; ok=True
    for c,o in presses:
      due=W0+o
      if t+dist(pos,c) > due: ok=False; break
      pos,t=c,due
    if not ok: continue
    for tt in range(t+1, t+40):
      if dist(pos,gate(tt)) <= tt-t:
        if tt <= e+R: return e+R-tt
        break
  return None
def check(name, gen, Rs):
  for R in Rs:
    tot=bad=0; mn=99
    for presses in gen():
      for W0 in range(6):
        tot+=1; s=feasible(presses,R,W0)
        if s is None: bad+=1
        else: mn=min(mn,s)
    print(f"{name} 머무는 {R}: 불가능 {bad}/{tot}, 가장 빠듯한 여유 {mn}")
def hard_anchor(): 
  for a in back: yield [(a,5)]
def hard_collapse():
  for a in back:
    for b in back:
      if a!=b: yield [(a,4),(b,6)]
def ug_wipe():
  for a in back:
    for b in back:
      if a!=b and dist(a,b)==1: yield [(a,5),(b,6)]
check("깊은 판 빛줄기 닻(뒷면 하나)", hard_anchor, [5])
check("깊은 판 무너지는 벽(뒷면 둘)", hard_collapse, [5,6,7])
check("무용담 전멸기(뒷면 둘)", ug_wipe, [6,7,8])
def hard_collapse2():
  for a in back:
    for b in back:
      if a!=b and dist(a,b)==1: yield [(a,3),(b,4)]
check("깊은 판 무너지는 벽 바꾼 안(뒷면 둘 붙여, 3·4라운드)", hard_collapse2, [5,6])
