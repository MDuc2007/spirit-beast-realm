# python3 plan.py [ảnh ra] : vẽ out_plan.txt thành bản đồ nhìn từ trên
import sys
from PIL import Image, ImageDraw
C={'Grass':(104,186,78),'LeafyGrass':(62,136,74),'Ground':(158,198,86),'Mud':(128,94,64),'Sand':(250,222,158),'Sandstone':(228,172,106),'Snow':(246,250,255),'Glacier':(170,218,246),'Ice':(150,212,246),'Basalt':(92,78,88),'CrackedLava':(255,112,36),'Rock':(146,146,154),'Slate':(132,100,190),'Limestone':(178,134,226),'Pavement':(210,192,240),'Cobblestone':(192,184,170),'Glass':(84,204,255),'ForceField':(112,44,206),'Fabric':(84,122,78),'Leather':(96,98,66),'Cardboard':(140,116,84),'Carpet':(136,194,98),'Plaster':(248,182,206),'Brick':(218,208,196),'Concrete':(112,126,150),'Granite':(112,146,124),'Pebble':(176,180,192),'Marble':(240,238,232),'Salt':(186,222,160),'CeramicTiles':(240,208,132)}
L=open('out_plan.txt',encoding='utf-8').read().split('\n'); _,X0,Z0,W,H,S=L[0].split(); X0,Z0,W,H,S=map(int,(X0,Z0,W,H,S)); K=4
im=Image.new('RGB',(W*K,H*K),(30,26,36)); d=ImageDraw.Draw(im)
for r in range(H):
    for c,v in enumerate(L[1+r].split(' ')):
        if v=='~': d.rectangle([c*K,r*K,c*K+K-1,r*K+K-1],fill=(40,130,190))
        elif v!='.':
            h,m=v.split(':'); f=1+max(-.15,min(.35,(int(h)-20)*.012)); d.rectangle([c*K,r*K,c*K+K-1,r*K+K-1],fill=tuple(min(255,int(x*f)) for x in C[m]))
P=lambda x,z:((float(x)-X0)/S*K,(float(z)-Z0)/S*K)
for l in L[1+H:]:
    t=l.split(' ')
    if t[0] in 'RBS': d.line([P(t[1],t[2]),P(t[3],t[4])],fill={'R':(255,240,120),'B':(150,80,30),'S':(0,80,255)}[t[0]],width=2 if t[0]!='B' else 4)
    if t[0]=='P':
        x,y=P(t[1],t[2]); r=float(t[3])/S*K; d.ellipse([x-r,y-r,x+r,y+r],outline=(255,0,80),width=2); d.text((x-r,y-6),t[4],fill=(0,0,0))
im.save(sys.argv[1] if len(sys.argv)>1 else 'out_plan.png')
