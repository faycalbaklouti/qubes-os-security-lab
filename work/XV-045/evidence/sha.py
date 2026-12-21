import hashlib,sys
for f in sys.argv[1:]:
    try:
        print(hashlib.sha256(open(f,'rb').read()).hexdigest(), f)
    except Exception as e:
        print('MISSING', f)
