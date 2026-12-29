import subprocess,numpy as np,os
S='/tmp/kits/snd/';O='/home/user/EducationalGoals/terraces_test/walk/assets/snd/';os.makedirs(O,exist_ok=True);R=44100
def rd(f,ch=1,ss=0,t=None):
    a=['ffmpeg','-v','error','-ss',str(ss),'-i',S+f]+(['-t',str(t)] if t else [])+['-f','f32le','-ac',str(ch),'-ar',str(R),'-']
    return np.frombuffer(subprocess.run(a,capture_output=True).stdout,np.float32).reshape(-1,ch).copy()
def wr(n,x,q='3',peak=None):
    if peak: x=x*peak/np.abs(x).max()
    subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ac',str(x.shape[1]),'-ar',str(R),'-i','-','-q:a',q,O+n],input=np.clip(x,-1,1).astype(np.float32).tobytes(),check=True)
def loop(x,s=2.0):
    n=int(s*R);k=np.linspace(0,1,n)[:,None];b=x[:-n].copy();b[:n]=x[:n]*np.sqrt(k)+x[-n:]*np.sqrt(1-k);return b
def rms(x,db): return np.tanh(x*10**(db/20)/np.sqrt((x**2).mean()))
def hp(x,f):  # simple rumble cut
    X=np.fft.rfft(x,axis=0);q=np.fft.rfftfreq(len(x),1/R);X*=np.clip(q/f,0,1)[:,None]**2;return np.fft.irfft(X,len(x),axis=0)
wr('birds.ogg',loop(rms(hp(rd('birds.wav',2,5,62),300),-26)))
wr('river.ogg',loop(rms(hp(rd('river.wav',1,5,32),120),-20)))
wr('wind.ogg',loop(rms(hp(rd('wind.wav',2,2,42),60),-26)))
wr('waves.ogg',loop(np.concatenate([rms(rd('waves.flac',1),-20)]),1.0))
for f in ['steps.ogg','sand.mp3','chop.ogg','splash.wav']:
    x=rd(f)[:,0];e=np.sqrt(np.convolve(x**2,np.ones(441)/441,'same'));th=e.max()*.12
    on=e>th;g=[];i=0;last=-99999
    for i in np.flatnonzero(on[1:]&~on[:-1]):
        if i-last>R*.16: g.append(i)
        last=i
    print(f,len(g))
    for j,a in enumerate(g):
        b=min(a+int(.34*R),g[j+1]-200 if j+1<len(g) else len(x));s=x[max(0,a-300):b].copy();s[-800:]*=np.linspace(1,0,800);s[:100]*=np.linspace(0,1,100)
        F=np.abs(np.fft.rfft(s))**2;q=np.fft.rfftfreq(len(s),1/R);c=(F*q).sum()/F.sum()
        print(' ',j,round(a/R,2),round(len(s)/R,2),'centroid',int(c),'peak',round(float(np.abs(s).max()),2))
        if f in('steps.ogg','sand.mp3'): wr(f'{f.split(".")[0]}_{j}.ogg',s[:,None],peak=.7)
wr('chop.ogg',rd('chop.ogg'),peak=.8);wr('splash.ogg',rd('splash.wav'),peak=.7);wr('win.ogg',rd('win.ogg',2),peak=.7)
wr('music.ogg',rd('herbe.mp3',2,0,150)*.8,'2')
