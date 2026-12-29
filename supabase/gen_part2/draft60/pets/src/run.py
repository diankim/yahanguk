import sys,os,glob
src=open('head.py').read()
for f in sorted(glob.glob('b*.py')): src+='\n'+open(f).read()
open('/home/user/wt60/supabase/gen_part2/draft60/pets/skins60.py','w').write(src)
