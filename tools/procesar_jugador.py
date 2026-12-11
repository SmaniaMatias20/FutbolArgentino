"""Recorta una hoja de jugador y la deja lista para el juego.

Uso (desde la carpeta del proyecto):
    python3 tools/procesar_jugador.py hoja.png azul_blanco

La hoja: PNG transparente, mirando a la derecha, 3 filas: correr (8), salto (7), patada (6).
Borra la sombra y el destello de la patada, alinea los cuadros por la cabeza y guarda
assets/jugadores/<kit>.png: tira de 21 cuadros de 150x150 con la cabeza centrada en (75, 52.5).
Requiere: pip install pillow numpy scipy
"""
from PIL import Image
import numpy as np, sys
from scipy import ndimage as nd
TAM=300; ANC=(150,105)
def bandas(m, gap=6):
    out=[];inb=False;vacio=0
    for i,v in enumerate(m):
        if v:
            if not inb: s=i;inb=True
            vacio=0; e=i
        elif inb:
            vacio+=1
            if vacio>=gap: out.append((s,e+1));inb=False
    if inb: out.append((s,e+1))
    return out
def filas(al):
    h=al.shape[0]; cnt=al.sum(1)
    c1=int(np.argmin(cnt[int(h*.28):int(h*.38)]))+int(h*.28)
    c2=int(np.argmin(cnt[int(h*.61):int(h*.71)]))+int(h*.61)
    return [(0,c1),(c1,c2),(c2,h)]
def limpiar(f, patada):
    a=f.copy(); r,g,b,al=[a[:,:,i].astype(int) for i in range(4)]
    h,w=al.shape
    mx=np.maximum(np.maximum(r,g),b); mn=np.minimum(np.minimum(r,g),b)
    ys=np.arange(h)[:,None]
    # sombra: gris oscuro poco saturado en la franja de abajo, separado del cuerpo por color
    vis=al>20
    bottom=np.where(vis.any(1))[0].max()
    sombra=vis&(mx-mn<25)&(mx<140)&(al<250)&(ys>bottom-22)
    a[sombra,3]=0
    if patada:
        # destello: manchas amarillas/naranjas que tocan el fondo (las franjas de la camiseta no)
        hsv=np.array(Image.fromarray(a[:,:,:3]).convert('HSV')).astype(int)
        hue,sat,val=hsv[:,:,0]*360//255,hsv[:,:,1],hsv[:,:,2]
        # cualquier mancha clara (destello de cualquier color): el cuerpo tiene contorno negro, el destello no
        amar=(al>20)&(val>110)
        lab,n=nd.label(amar)
        fondo=al<20
        for i in range(1,n+1):
            m=lab==i
            borde=nd.binary_dilation(m,iterations=2)&~m
            if borde.sum() and (borde&fondo).sum()/borde.sum()>0.25:
                a[nd.binary_dilation(m,iterations=1),3]=0
        a[(a[:,:,3]<170)&(ys>h*0.55),3]=0   # restos semitransparentes del destello
    # restos sueltos: quedarse con el componente grande
    lab,n=nd.label(a[:,:,3]>20)
    if n>1:
        sizes=nd.sum(np.ones_like(lab),lab,range(1,n+1)); keep=np.argmax(sizes)+1
        a[(lab!=keep)&(lab>0),3]=0
    return a
def ancla(a):
    vis=a[:,:,3]>20; ys=np.where(vis.any(1))[0]; top=ys.min()
    sub=vis[top+25:top+135]; yy,xx=np.nonzero(sub)
    return xx.mean(), top+25+yy.mean()
def procesar(hoja, kit):
    im=np.array(Image.open(hoja).convert('RGBA'))
    al=im[:,:,3]>20
    frames=[]
    for ri,(y0,y1) in enumerate(filas(al)):
        cols=[c for c in bandas(al[y0:y1].any(0)) if c[1]-c[0]>60]
        n=[8,7,6][ri]
        while len(cols)<n:   # dos cuadros pegados (pelo largo): partir el más ancho donde hay menos dibujo
            w=max(range(len(cols)),key=lambda i:cols[i][1]-cols[i][0]); c0,c1=cols[w]
            cnt=al[y0:y1,c0:c1].sum(0); m=len(cnt)//4
            corte=c0+m+int(np.argmin(cnt[m:len(cnt)-m]))
            cols[w:w+1]=[(c0,corte),(corte,c1)]
        for c0,c1 in cols[:[8,7,6][ri]]:
            f=limpiar(im[y0:y1,c0:c1], ri==2)
            ax,ay=ancla(f)
            can=Image.new('RGBA',(TAM,TAM))
            can.alpha_composite(Image.fromarray(f),(int(round(ANC[0]-ax)),int(round(ANC[1]-ay))))
            frames.append(can)
    if len(frames)!=21:
        sys.exit("Se esperaban 21 cuadros (8+7+6) y se encontraron %d: revisar la hoja" % len(frames))
    tira=Image.new('RGBA',(TAM*21,TAM))
    for i,fr in enumerate(frames): tira.paste(fr,(i*TAM,0))
    tira=tira.resize((TAM*21//2,TAM//2),Image.LANCZOS)
    salida='assets/jugadores/%s.png'%kit
    tira.save(salida)
    print('listo:',salida)

if __name__=='__main__':
    if len(sys.argv)!=3:
        sys.exit(__doc__)
    procesar(sys.argv[1], sys.argv[2])
