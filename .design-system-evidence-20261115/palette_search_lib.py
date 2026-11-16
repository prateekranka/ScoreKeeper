import random
import sys
from itertools import combinations
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent / 'vendor'))
from coloraide import Color

random.seed(15112026)
MATRICES = {
    'normal': ((1,0,0),(0,1,0),(0,0,1)),
    'protanopia': ((.152286,1.052583,-.204868),(.114503,.786281,.099216),(-.003882,-.048116,1.051998)),
    'deuteranopia': ((.367322,.860646,-.227968),(.280085,.672501,.047413),(-.011820,.042940,.968881)),
}
LIGHT = ['1F44B5','E1251B','F7C400','005D2D','E75C16','8A4B24','00838F','D43A73']
DARK = ['2E54CC','D2281F','EDBB00','76D69D','FF8B4A','D99762','56C8D2','F27AA4']
def rgb(h): return [int(h[i:i+2],16)/255 for i in (0,2,4)]
def linear(v): return v/12.92 if v <= .04045 else ((v+.055)/1.055)**2.4
def encode(v): return 12.92*v if v <= .0031308 else 1.055*v**(1/2.4)-.055
def sim(h,m):
    vals=list(map(linear,rgb(h)))
    out=[encode(max(0,min(1,sum(x*y for x,y in zip(row,vals))))) for row in m]
    return Color('srgb',out).convert('lab-d65')
def luminance(h): return sum(x*y for x,y in zip(map(linear,rgb(h)),(.2126,.7152,.0722)))
def contrast(a,b):
    x,y=sorted([luminance(a),luminance(b)])
    return (y+.05)/(x+.05)
def select(existing,theme):
    tables=[[sim(h,m) for h in existing] for m in MATRICES.values()]
    selected=[]
    for n in range(7):
        best=None
        for _ in range(350):
            h=''.join(f'{random.randrange(256):02X}' for _ in range(3))
            if h in existing: continue
            # Keep the new swatches visible on paper, with edge fallback allowed.
            if contrast(h,'F6F5F0' if theme=='light' else '161616') < 1.5: continue
            labs=[sim(h,m) for m in MATRICES.values()]
            distances=[[x.delta_e(y,method='2000') for y in table] for x,table in zip(labs,tables)]
            # Maximise separation from all existing and selected seats across all views.
            score=min(min(v) for v in distances)
            if best is None or score>best[0]:best=(score,h,labs)
        score,h,labs=best
        existing.append(h);selected.append((h,round(score,2)))
        for table,lab in zip(tables,labs):table.append(lab)
    return selected
