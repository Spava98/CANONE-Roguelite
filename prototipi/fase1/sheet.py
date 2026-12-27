import json,sys,os
from PIL import Image,ImageDraw
R='C:/Users/loren/Desktop/RogueLite/godot/'; A=R+'assets/anim/'; O=os.path.dirname(os.path.abspath(__file__))+'/'
BG=(58,62,78,255)
def J(p): return json.load(open(p,encoding='utf8'))
def strip(img,w,h,c,r=0): return img.crop((c*w,r*h,c*w+w,r*h+h))
def grid(name,rows,k,cols=1,gap=6):
    # rows: list (label,[imgs])
    cells=[]
    for lab,ims in rows:
        W=sum(i.width*k+gap for i in ims); H=max(i.height for i in ims)*k+14
        c=Image.new('RGBA',(W,H),BG); d=ImageDraw.Draw(c); d.text((2,0),lab,fill='white'); x=0
        for i in ims:
            s=i.resize((i.width*k,i.height*k),0); c.alpha_composite(s,(x,14)); x+=i.width*k+gap
        cells.append(c)
    out=[cells[i:i+cols] for i in range(0,len(cells),cols)]
    cols=min(cols,len(out[0])); cw=[max(r[c].width for r in out if c<len(r)) for c in range(cols)]
    H=sum(max(c.height for c in r)+gap for r in out)
    im=Image.new('RGBA',(sum(cw)+gap*cols,H),(30,32,42,255)); y=0
    for r in out:
        x=0
        for j,c in enumerate(r): im.paste(c,(x,y)); x+=cw[j]+gap
        y+=max(c.height for c in r)+gap
    im.save(O+name+'.png'); print(name,im.size)
B={'navata':'sordina stonatore basso corista annegato mantice risacca goccia chierico zampillo anguilla cappellano',
'canneto':'tromba cornetta ottavino flicorno piatti sassofono tuba trombone fagotto leggio bombarda cimbasso',
'biblioteca':'tarlo pagina copista inchiostro tomo segnalibro ceralacca lettore bibliotecaria zittitore archivista censore',
'campanile':'rintocco campanella lancetta pendolo batacchio gargolla carillon orologiaio campanaro corda cupola bronzo'}
if __name__=='__main__':
    m=sys.argv[1]
    if m=='enemies':
        sz=J(A+'enemies2.json')['size']
        for b,l in B.items():
            l=l.split()
            for p in (0,1):
                rows=[]
                for e in l[p*6:p*6+6]:
                    im=Image.open(A+f'enemy2_{e}.png').convert('RGBA'); w,h=sz[e]
                    rows.append((e,[strip(im,w,h,f) for f in (0,10,13)]))
                grid(f'en_{b}{p}',rows,4,2)
    if m=='boss':
        ids=sys.argv[2].split(',')
        for q in ids:
            j=J(A+q+'.json'); im=Image.open(A+q+'.png').convert('RGBA'); an=j['anims']
            ks=[k for k in an if any(t in k for t in ('idle','act','death','spent','open','shut','passo','walk','_su','tilt','suona','rotola','posa','fila','marcia'))][:12]
            print(q,j['w'],j['h'],len(an),im.size,list(an)[:6])
            grid('bo_'+q,[(k,[strip(im,j['w'],j['h'],min(f,an[k]['n']-1),an[k]['row']) for f in (0,)]) for k in ks],4 if j['w']<90 else 3,4 if j['w']<130 else 2)
