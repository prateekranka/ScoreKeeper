import json
from pathlib import Path
from PIL import Image, ImageDraw
from palette_search_lib import MATRICES, rgb, linear, encode
p=Path(__file__).parent
palette=json.loads((p/'palette.json').read_text())
names=['blue','red','yellow','green','orange','brown','teal','pink','violet','lime','navy','wine','slate','sand','magenta']
im=Image.new('RGB',(1200,690),'white')
draw=ImageDraw.Draw(im)
for side,theme in enumerate(('light','dark')):
    for row,(name,matrix) in enumerate(MATRICES.items()):
        y=side*345+row*115
        draw.text((8,y+8),f'{theme} {name}',fill='black')
        for i,value in enumerate(palette[theme]):
            channels=[linear(x) for x in rgb(value)]
            color=tuple(round(255*encode(max(0,min(1,sum(a*b for a,b in zip(r,channels)))))) for r in matrix)
            x=160+i*68
            draw.rectangle((x,y+2,x+60,y+72),fill=color)
            draw.text((x,y+80),f'{i+1} {names[i]}',fill='black')
im.save(p/'palette-simulation.png')
