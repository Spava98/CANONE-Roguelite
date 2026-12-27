# Tavola della fase 1: legge i fogli del gioco, non li modifica. Uso: python tavola.py (serve Pillow)
import re, textwrap
from sheet import *
from PIL import ImageFont
O=os.path.dirname(os.path.abspath(__file__))+'/'
sz=J(A+'enemies2.json')['size']
def crop(i): return i.crop(i.getbbox())
def en(i): im=Image.open(A+f'enemy2_{i}.png').convert('RGBA'); return crop(strip(im,*sz[i],0))
def bo(q,k='f1_idle'):
    j=J(A+q+'.json'); im=Image.open(A+q+'.png').convert('RGBA'); return crop(strip(im,j['w'],j['h'],0,j['anims'][k]['row']))
def he(i): im=Image.open(A+f'hero_{i}.png').convert('RGBA'); a,b=strip(im,22,30,0,0),strip(im,22,30,0,2); o=Image.new('RGBA',(46,30)); o.paste(a,(0,0)); o.paste(b,(24,0)); return crop(o)
def npc(i): v=J(R+'assets/hub/npcs.json')['npc'][i]; return crop(strip(Image.open(R+f'assets/hub/npc_{i}.png').convert('RGBA'),76,60,v['talk']))
def dummy():
    t=open(R+'view/sagrato_view.gd',encoding='utf8').read()
    rows=re.findall(r'"([^"]+)"',re.search(r'DUMMY_ROWS := \[(.*?)\]',t,re.S)[1]); ink=dict(re.findall(r'"(\w)": *"(#\w+)"',re.search(r'DUMMY_INK[^{]*\{(.*?)\}',t,re.S)[1]))
    o=Image.new('RGBA',(len(rows[0]),len(rows)))
    for y,r in enumerate(rows):
        for x,c in enumerate(r):
            if c!='.': h=ink[c]; o.putpixel((x,y),tuple(int(h[k:k+2],16) for k in (1,3,5))+(255,))
    return o
def shot(f,box): # ritaglio di uno screenshot in gioco (3 px = 1 px di gioco)
    p=O+f
    i=Image.open(p).convert('RGBA'); i=i.resize((i.width//3,i.height//3),0); return i.crop(box)
def pic(p,box): return crop(Image.open(R+'assets/'+p).convert('RGBA').crop(box))
RIF=[('Timpanista',bo('mini_timpanista'),'Spalle e avambracci a sfera, busto a barile, mani a palla'),
('Sagrestano',bo('mini_sagrestano'),'Gobba = una sfera, veste = un cilindro, braccia = tubi'),
('Cantoria',bo('mini_cantoria'),'I tre coristi sono tre uova uguali appoggiate su una scatola'),
('Basso',en('basso'),'Cupola + cilindro + testa e pugno a palla'),
('Corista',en('corista'),'Testa a palla su due cilindri impilati'),
('Chierico',en('chierico'),'Testa a uovo sopra un cono liscio'),
('Tuba',en('tuba'),'Pancia a palla, collo a cono, mani a palla, scarpe staccate'),
('Cornetta',en('cornetta'),'Palla + tubo + disco; gonna e piedi sono blocchi a parte'),
('Cimbasso',en('cimbasso'),'Cilindri e anelli in fila, mano a palla'),
('Lettore',en('lettore'),'Mezza sfera + cappotto a cilindro; il volto sparisce'),
('Batacchio',en('batacchio'),'Tre palle: testa, corpo e pugno'),
('Orologiaio',en('orologiaio'),'Testa a sfera, gilè e calzoni a cilindro')]
DUB=[('Orologio Rovescio',shot('gioco_orologio.png',(118,128,216,232)),'Cerchio + 2 cilindri staccati. Voluto dalla scheda §22. Consiglio: rifare'),
('Ventilabro',bo('boss2_ventilabro','f1_open'),'Rettangolo + cerchi; la lore lo dice vivo (tendini, polmone). Consiglio: rifare'),
('Mantice',en('mantice'),'Assi impilate, becco a cono, occhi a palla. Consiglio: rifare'),
('Trombettiere',bo('mini_trombettiere','f1_act_nota_2'),'Figura unica da fermo; quando soffia il petto è una palla. Consiglio: solo il petto'),
('Coro dei muti',crop(strip(Image.open(A+'event2_coro_dei_muti.png').convert('RGBA'),J(A+'event2_coro_dei_muti.json')['w'],J(A+'event2_coro_dei_muti.json')['h'],0)),'Tre cilindri con un cono in testa. Consiglio: rifare'),
('Ottonaio',bo('boss2_ottonaio','f2_idle'),'Il braccio d\'ottone è a palle, il resto è organico. Consiglio: non toccare'),
('Pendolo',en('pendolo'),'Cassa e dischi: è un orologio a pendolo. Consiglio: non toccare'),
('Lancetta',en('lancetta'),'Anello + asta + punta: è una lancetta. Consiglio: non toccare'),
('Piatti',en('piatti'),'I dischi sono l\'idea; il corpo in mezzo è un blocco. Consiglio: non toccare'),
('Bombarda',en('bombarda'),'Cilindro e ruota: è un cannone. Consiglio: non toccare'),
('Cupola',en('cupola'),'Semisfera + tamburo + colonne: è un tetto. Consiglio: non toccare'),
('Contrappeso',bo('mini_contrappeso'),'Blocco di pietra con catene, come da lore. Consiglio: non toccare'),
('Scampanio',shot('gioco_scampanio.png',(195,34,292,152)),'Castello di travi, campane appese dal gioco. Consiglio: non toccare'),
('Carillonista',bo('mini_carillonista'),'Soldatino a molla, rigido per design. Consiglio: non toccare'),
('Indice',bo('boss2_indice'),'Mano organica su un mobile, come da lore. Consiglio: non toccare')]
DUB+=[(n,he(i),'Testa tonda da «chibi», di lato si legge la palla. Vedi domanda 2') for n,i in [('Corifea','corifea'),('Solista','solista'),('Gemella','gemella'),('Organista','organista'),('Campanaro','campanaro'),('Muta','muta'),('Prima Voce','prima_voce')]]
def e(n,i,m): return (n,en(i),m)
NO=[e('Sordina','sordina','bestiola unica'),e('Stonatore','stonatore','spettro continuo'),e('Annegato','annegato','corpo e capelli fusi'),e('Risacca','risacca','massa d\'acqua'),e('Goccia','goccia','una goccia sola'),e('Zampillo','zampillo','fonte scolpita'),e('Anguilla','anguilla','corpo unico'),e('Cappellano','cappellano','saio continuo'),
e('Tromba','tromba','strumento e giubba uniti'),e('Ottavino','ottavino','sagoma sottile unica'),e('Flicorno','flicorno','cavallo leggibile'),e('Sassofono','sassofono','curva a S continua'),e('Trombone','trombone','coulisse = arma'),e('Fagotto','fagotto','fascio e corpo uniti'),e('Leggio','leggio','foglio su un\'asta'),
e('Tarlo','tarlo','larva unica'),e('Pagina Volante','pagina','un foglio solo'),e('Copista','copista','saio continuo'),e('Calamaio','inchiostro','boccetta unica'),e('Tomo','tomo','un libro solo'),e('Segnalibro','segnalibro','nastro unico'),e('Ceralacca','ceralacca','cera fusa'),e('Bibliotecaria','bibliotecaria','abito continuo'),e('Zittitore','zittitore','campana di vetro'),e('Schedario','archivista','mobile che si piega'),e('Censore','censore','manto continuo'),
e('Rintocco','rintocco','una campana sola'),e('Campanella','campanella','una campana sola'),e('Gargolla','gargolla','RIFERIMENTO'),e('Carillon','carillon','scatola unica'),e('Tiracorde','campanaro','figura raccolta'),e('Corda','corda','corpo unico'),e('Bronzo','bronzo','massa colata'),
('Organaro',bo('boss2_organaro'),'figura fusa alla consolle'),('Acquasantiera',bo('boss2_acquasantiera'),'RIFERIMENTO'),('Corale',bo('boss2_corale'),'un libro solo'),('Fanfara',bo('boss2_fanfara','f1_marcia_s'),'tre figure intere'),('Bibliotecario',bo('boss2_bibliotecario'),'RIFERIMENTO'),('Palinsesto',bo('boss2_palinsesto'),'una pergamena'),('Campanone',bo('boss2_campanone','f2_idle'),'una campana sola'),('Silenzio',bo('boss2_silenzio'),'sagoma unica'),('Rilegatore',bo('mini_rilegatore'),'corpo e grembiule fusi'),('Amanuense',bo('mini_amanuense'),'figura raccolta'),
('Maestro',npc('maestro'),'figura intera'),('Liutaio',npc('liutaio'),'figura intera'),('Custode',npc('custode'),'saio continuo'),('Archivista',npc('archivista'),'figura intera'),('Campanara',npc('campanara'),'figura intera')]
for n,i in [('Cantore ferito','cantore_ferito'),('Mercante','mercante_d_ombre'),('Organista cieco','organista_cieco'),('Scommessa','scommessa'),('Fonte torbida','fonte_torbida'),('Metronomo','metronomo_infranto'),('Pozzo','pozzo_dei_desideri'),('Spartito','spartito_proibito'),('Specchio nero','specchio_nero')]:
    j=J(A+f'event2_{i}.json'); NO.append((n,crop(strip(Image.open(A+f'event2_{i}.png').convert('RGBA'),j['w'],j['h'],0)),'scena evento: '+('figura intera' if i in('cantore_ferito','mercante_d_ombre','organista_cieco','scommessa') else 'oggetto')))
NO+=[('Contrabbasso',dummy(),'bersaglio di prova'),('Coro del Silenzio',pic('anim/silenzio_coro.png',(0,0,40,56)),'sagome uniche'),('Coro del Sagrato',pic('hub/choir.png',(74,0,100,50)).transpose(1),'riflesso piatto'),('Coro del titolo',pic('title/choir.png',(70,0,160,40)).transpose(1),'riflesso piatto')]
f=lambda s,b=0: ImageFont.truetype('C:/Windows/Fonts/'+('segoeuib.ttf' if b else 'segoeui.ttf'),s)
W=1900
def group(title,col,items,k,minw,lines):
    rows=[[]]; x=0
    for it in items:
        w=max(it[1].width*k+24,minw)
        if x+w>W-20: rows.append([]); x=0
        rows[-1].append((it,w)); x+=w+10
    th=24+lines*19; H=60+sum(max(i[1].height*k for i,_ in r)+th+26 for r in rows)
    im=Image.new('RGBA',(W,H),(24,26,34,255)); d=ImageDraw.Draw(im); d.rectangle((0,0,W,46),fill=col); d.text((14,6),title,font=f(24,1),fill='white'); y=56
    for r in rows:
        h=max(i[1].height*k for i,_ in r); x=10
        for (n,s,m),w in r:
            d.rectangle((x,y,x+w,y+h+th+12),fill=BG); b=s.resize((s.width*k,s.height*k),0); im.alpha_composite(b,(x+(w-b.width)//2,y+6+h-b.height))
            d.text((x+8,y+h+10),n,font=f(16,1),fill='white')
            for q,l in enumerate(textwrap.wrap(m,max(10,int((w-12)/7.0)))[:lines]): d.text((x+8,y+h+31+q*18),l,font=f(13),fill=(200,205,220))
            x+=w+10
        y+=h+th+26
    return im
if __name__=='__main__':
    print(len(RIF),len(DUB),len(NO))
    g=[group(f'DA RIFARE ({len(RIF)})',(170,50,60),RIF,4,220,4),group(f'DUBBIO ({len(DUB)}): decidi tu',(170,120,30),DUB,3,215,5),group(f'DA NON TOCCARE ({len(NO)})',(40,120,80),NO,2,140,2)]
    for n,i in zip(('tavola_1_da_rifare','tavola_2_dubbi','tavola_3_da_non_toccare'),g): i.convert('RGB').save(O+n+'.png'); print(n,i.size)
    o=Image.new('RGB',(W,sum(i.height for i in g))); y=0
    for i in g: o.paste(i,(0,y)); y+=i.height
    o.save(O+'tavola_completa.png')
