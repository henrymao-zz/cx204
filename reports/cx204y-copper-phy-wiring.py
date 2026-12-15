# Apply the PHY wiring AsterNOS uses on this board (CPSS init log, SAI 1.6.3):
#   ports 0-7:  SMI0 addr 8-15   ports 8-15: SMI0 addr 16-23   ports 16-23: SMI1 addr 8-15
# signature = md5(hex(md5(xml)) . "PresteraSaiMd5Secret")
import re, sys, hashlib
src, dst = sys.argv[1], sys.argv[2]
s = open(src).read()
def fix(m):
    b = m.group(0)
    pn = int(re.search(r'portNumber[^>]*>(\d+)<', b).group(1))
    if pn > 23 or 'alaska-88E1780' not in b:
        return b
    if pn < 8:    addr, smi = 8 + pn, 0
    elif pn < 16: addr, smi = 16 + (pn - 8), 0
    else:         addr, smi = 8 + (pn - 16), 1
    b = re.sub(r'(phyAddr[^>]*>)\d+(<)', r'\g<1>%d\2' % addr, b)
    b = re.sub(r'(smiItf[^>]*>)\d+(<)', r'\g<1>%d\2' % smi, b)
    return b
out = re.sub(r'<askboardplt:portMap-list>.*?</askboardplt:portMap-list>', fix, s, flags=re.S)
open(dst, 'w').write(out)
d = open(dst, 'rb').read()
open(dst[:-4] + '.md5', 'w').write(hashlib.md5(hashlib.md5(d).hexdigest().encode() + b'PresteraSaiMd5Secret').hexdigest())
print("patched", dst)
