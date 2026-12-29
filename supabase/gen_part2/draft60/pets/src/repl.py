import sys,re
fn,key,newf=sys.argv[1:4]
s=open(fn).read(); new=open(newf).read().strip('\n')+'\n'
i=s.index("S('%s'"%key)
# block starts at preceding "P = {" line
st=s.rfind('\nP = {',0,i)+1
en=s.find('\nP = {',i)
en=len(s) if en<0 else en+1
s=s[:st]+new+('\n' if en<len(s) else '')+s[en:]
open(fn,'w').write(s)
