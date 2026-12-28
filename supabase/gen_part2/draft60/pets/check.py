exec(open('preview.py').read().replace('\nmain()', ''))
for p in load_new():
    for f in ('baby','adult'):
        try: build_form(p[f], p['id']+'.'+f)
        except SystemExit as e: print(e)
