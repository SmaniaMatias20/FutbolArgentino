"""Genera las máscaras de botines (assets/jugadores/botines/...) a partir de los sprites de jugadores.
Uso: python3 tools/mascaras_botines.py   (rehacer cada vez que se agrega o cambia un sprite)"""
from PIL import Image;import numpy as np,sys
from scipy import ndimage as nd
def mascara(a):
    rgb=a[...,:3].astype(int);l=rgb.mean(2);sat=rgb.max(2)-rgb.min(2)
    cand=(l>14)&(l<150)&(sat<45)&(a[...,3]>100)
    out=np.zeros(l.shape,bool)
    for f in range(a.shape[1]//150):
        sl=np.s_[:,f*150:(f+1)*150]; c=cand[sl].copy(); c[:75]=False
        lab,n=nd.label(c)
        # figura: bbox de alpha
        al=a[sl][...,3]>100; ys=np.where(al.any(1))[0]; bottom=ys.max()
        for i in range(1,n+1):
            m=lab==i; area=m.sum()
            if area<12: continue
            yy,xx=np.where(m)
            # botin: componente chico, cerca del borde inferior de la figura o en el extremo de la pierna
            X0=np.where(al.any(0))[0].min();X1=np.where(al.any(0))[0].max()
            if area>=260:
                yi,xi=np.indices(m.shape); sub=m&((yi>=bottom-11)|(xi>=X1-13))
                if sub.sum()>=12: out[sl]|=sub
                continue
            if area<260 and (yy.max()>=bottom-8 or xx.max()>=np.where(al.any(0))[0].max()-10 or xx.min()<=X0+10 or (yy.mean()>92 and abs(xx.mean()-(X0+X1)/2)>12)):
                out[sl]|=nd.binary_dilation(m,iterations=1)&cand[sl]
    return out
if __name__ == "__main__":
    import glob, os
    for f in sorted(glob.glob("assets/jugadores/*.png")) + sorted(glob.glob("assets/jugadores/equipos/*.png")):
        m = mascara(np.array(Image.open(f).convert("RGBA")))
        dst = f.replace("assets/jugadores/", "assets/jugadores/botines/")
        Image.fromarray((m * 255).astype(np.uint8), "L").save(dst)
        print(dst, int(m.sum()))
