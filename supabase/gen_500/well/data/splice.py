import subprocess
y=subprocess.check_output(['python3','data/sig_gen.py']).decode().strip()
r=open('a_rules.sql').read()
i=r.index("from (select (jsonb_build_object('sig'") if "from (select (jsonb_build_object('sig'" in r else r.index("from (select jsonb_build_object('sig'")
j=r.index(" y) yq, (select jsonb_build_object(\n",i)-1
open("a_rules.sql","w").write(r[:i]+"from (select "+y+r[j+1:])
