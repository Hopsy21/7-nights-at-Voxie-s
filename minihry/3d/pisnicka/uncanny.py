"""Zvuk uncanny částí: vlastní písnička postavy pozpátku a zpomalená, hluboký drone, dech, prázdná kazeta. python uncanny.py <složka audio>"""
import os, sys, numpy as np, soundfile as sf
from scipy.signal import butter, lfilter
from song import save
D=sys.argv[1]; SR=44100; L=26; n=L*SR; t=np.arange(n)/SR
ALL=(('voxie',138,.42,41.2),('cocoa',108,.50,46.2),('squirm',152,.36,38.9),('hollow',96,.55,36.7),('staff',104,.40,43.6),
 ('burnt',126,.44,39.0),('shadow',92,.55,43.6),('broken',144,.36,36.7),('hare',84,.60,34.6),('svoxie',76,.62,32.7),('advert',126,.40,41.2),('rewind',124,.42,38.9),('nvoxie',88,.55,33.0),('nbunny',80,.58,35.0))
def f(x,a,b=None): B,A=butter(2,[a/(SR/2),b/(SR/2)],'band') if b else butter(2,a/(SR/2)); return lfilter(B,A,x)
for i,(nm,bpm,k,base) in enumerate([q for q in ALL if os.path.exists(f'{D}/tape_{q[0]}.ogg')]):
    R=np.random.default_rng(i); x,_=sf.read(f'{D}/tape_{nm}.ogg'); s=int((64 if nm!='staff' else 20)*60/bpm*SR); x=x[s:s+int(L*k*SR)][::-1]
    y=np.interp(np.arange(n)*k*(1+.02*np.sin(t*1.1)),np.arange(len(x)),x,right=0); y=f(y,900)*.55*np.clip((t-5)/6,0,1)
    dr=sum(np.sin(2*np.pi*base*q*t+3*np.sin(2*np.pi*.07*(j+1)*t))/(j+1) for j,q in enumerate((1,1.06,1.5,2.12,2.98)))*.16*np.clip(t/3,0,1)*(1+.25*np.sin(2*np.pi*.31*t))
    br=f(R.standard_normal(n),350,1400)*np.maximum(0,np.sin(2*np.pi*.26*t))**2*.35*np.clip((t-9)/4,0,1)
    hi=np.sin(2*np.pi*(base*32+4*np.sin(t*.9))*t)*.018*np.clip((t-12)/8,0,1); z=y+dr+br+hi+R.standard_normal(n)*.006
    z[:int(.25*SR)]*=np.linspace(0,1,int(.25*SR)); z[-int(.05*SR):]*=np.linspace(1,0,int(.05*SR)); save('unc_'+nm,np.tanh(z*1.25)*.8,D)
