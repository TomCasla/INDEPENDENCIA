"""El ícono del juego (el del .exe y el de la ventana). Primero, los modelos:
godot --path . --script res://herramientas/sacar_icono.gd -- <carpeta>
python herramientas/armar_icono.py <carpeta> [jinete|general|sol]
Deja iconos/juego/icono.png y Independencia.ico. Para que se vea en chico, los tamaños menores llevan un dibujo más cercano."""
from PIL import Image,ImageDraw,ImageFilter,ImageChops
import math,sys
N=1024
D=sys.argv[1]
def grad(a,b,r=False):
    g=Image.new('RGB',(N,N))
    if r:
        m=Image.radial_gradient('L').resize((N,N))
    else: m=Image.linear_gradient('L').resize((N,N))
    return Image.composite(Image.new('RGB',(N,N),b),Image.new('RGB',(N,N),a),m).convert('RGBA')
def placa(a,b,r=True):
    m=Image.new('L',(N,N),0); ImageDraw.Draw(m).rounded_rectangle((36,36,N-36,N-36),190,fill=255)
    out=Image.new('RGBA',(N,N))
    oro=grad((255,226,140),(140,88,28)); out.paste(oro,(0,0),m)
    m2=Image.new('L',(N,N),0); ImageDraw.Draw(m2).rounded_rectangle((66,66,N-66,N-66),162,fill=255)
    out.paste(grad(a,b,r),(0,0),m2); return out,m2
def sol(cx,cy,R,rayo,cara=False):
    S=2; im=Image.new('L',(N*S,N*S),0); d=ImageDraw.Draw(im)
    for i in range(32):
        t=i*math.tau/32-math.pi/2; w=.085
        p=lambda r,a:((cx+r*math.cos(a))*S,(cy+r*math.sin(a))*S)
        if i%2==0: d.polygon([p(R*.9,t-w),p(rayo,t),p(R*.9,t+w)],fill=255)
        else:
            iz=[];de=[]
            for k in range(25):
                u=k/24; r=R*.9+(rayo*.94-R*.9)*u; o=.045*math.sin(u*math.tau*1.25); g=w*.75*(1-u)
                iz.append(p(r,t+o-g)); de.append(p(r,t+o+g))
            d.polygon(iz+de[::-1],fill=255)
    d.ellipse(((cx-R)*S,(cy-R)*S,(cx+R)*S,(cy+R)*S),fill=255)
    m=im.resize((N,N),Image.LANCZOS)
    o=grad((255,222,110),(224,140,30)); o.putalpha(m); return o
def sombra(im,o=16,b=16,al=150):
    a=im.getchannel('A'); s=Image.new('RGBA',(N,N),(10,8,20,0)); s.putalpha(ImageChops.offset(a,o//2,o).filter(ImageFilter.GaussianBlur(b)).point(lambda v:v*al//255)); return s
def contorno(im,g,c):
    a=im.getchannel('A').filter(ImageFilter.MaxFilter(g)).filter(ImageFilter.GaussianBlur(1.5)); s=Image.new('RGBA',(N,N),c); s.putalpha(a); return s
def poner(f,ancho,x,y,espejo=False):
    i=Image.open(f).convert('RGBA'); i=i.crop(i.getbbox()); 
    if espejo: i=i.transpose(0)
    k=ancho/i.height; i=i.resize((int(i.width*k),int(i.height*k)),Image.LANCZOS)
    c=Image.new('RGBA',(N,N)); c.paste(i,(int(x-i.width/2),int(y-i.height/2))); return c
def A():
    p,m=placa((38,72,130),(9,16,38)); s=sol(512,520,270,445); 
    out=p; t=Image.new('RGBA',(N,N)); t.alpha_composite(s); out.alpha_composite(t)
    j=poner(D+'/jinete.png',930,500,505)
    out.alpha_composite(contorno(j,11,(22,14,16,255))); out.alpha_composite(j); return out
def B():
    p,m=placa((150,205,240),(44,98,160)); s=sol(512,470,330,520); s.putalpha(ImageChops.multiply(s.getchannel('A'),m)); p.alpha_composite(s)
    j=poner(D+'/busto.png',870,512,560); j2=Image.new('RGBA',(N,N)); j2.paste(j,(0,0)); 
    q=Image.new('L',(N,N),0); d=ImageDraw.Draw(q); d.rectangle((0,0,N,700),fill=255); q=ImageChops.lighter(q,m)
    for z in (contorno(j,11,(22,14,16,255)),j):
        z.putalpha(ImageChops.multiply(z.getchannel('A'),q)); p.alpha_composite(z)
    return p
def sable(esp):
    S=2; im=Image.new('RGBA',(N*S,N*S)); d=ImageDraw.Draw(im)
    def cur(u,g): # curva de la hoja
        x=250+u*590; y=800-u*640+120*math.sin(u*math.pi)*.8
        return ((x+g*.72)*S,(y+g*.72)*S)
    u0=[k/40 for k in range(41)]
    f=lambda u:23*(1-max(0,(u-.8)/.2)**2)
    borde=[cur(u,-f(u)-9) for u in u0]+[cur(u,f(u)+9) for u in u0[::-1]]
    d.polygon(borde,fill=(24,18,24,255)); d.polygon([cur(u,-f(u)) for u in u0]+[cur(u,f(u)) for u in u0[::-1]],fill=(226,232,240,255)); d.polygon([cur(u,2) for u in u0]+[cur(u,f(u)) for u in u0[::-1]],fill=(150,162,180,255))
    o=(236,176,60,255); n=(24,18,24,255)
    d.line([(250*S,800*S),(165*S,885*S)],fill=n,width=74*S); d.line([(250*S,800*S),(170*S,880*S)],fill=(92,40,26,255),width=50*S)
    d.arc((130*S,770*S,330*S,960*S),-60,175,fill=n,width=46*S); d.arc((138*S,778*S,322*S,952*S),-60,175,fill=o,width=28*S)
    d.line([(205*S,755*S),(300*S,850*S)],fill=n,width=52*S); d.line([(210*S,760*S),(295*S,845*S)],fill=o,width=34*S)
    im=im.resize((N,N),Image.LANCZOS); return im.transpose(0) if esp else im
def C():
    p,m=placa((150,205,240),(40,92,156))
    b=Image.new('RGBA',(N,N)); ImageDraw.Draw(b).rectangle((0,350,N,674),fill=(244,240,228,255)); b.putalpha(ImageChops.multiply(b.getchannel('A'),m)); p.alpha_composite(b)
    for e in (0,1):
        s=sable(e); p.alpha_composite(sombra(s)); p.alpha_composite(s)
    s=sol(512,512,165,315); p.alpha_composite(contorno(s,17,(110,56,14,255))); p.alpha_composite(s)
    d=ImageDraw.Draw(p); c=(122,66,16,255)
    d.arc((400,455,490,520),200,340,fill=c,width=11); d.arc((534,455,624,520),200,340,fill=c,width=11)
    for x in (446,578): d.ellipse((x-22,484,x+22,514),fill=c)
    d.line([(512,490),(500,560),(524,562)],fill=c,width=10,joint='curve'); d.arc((448,540,576,614),25,155,fill=c,width=13)
    return p
def chico(cual):
    if cual!='jinete': return {'general':B,'sol':C}[cual]()
    p,m=placa((38,72,130),(9,16,38)); s=sol(560,512,330,500); s.putalpha(ImageChops.multiply(s.getchannel('A'),m)); p.alpha_composite(s)
    j=poner(D+'/jinete.png',1500,560,745)
    for z in (contorno(j,31,(22,14,16,255)),j):
        z.putalpha(ImageChops.multiply(z.getchannel('A'),m)); p.alpha_composite(z)
    return p
if __name__=='__main__':
    import io,struct
    cual=sys.argv[2] if len(sys.argv)>2 else 'jinete'
    g={'jinete':A,'general':B,'sol':C}[cual](); q=chico(cual)
    g.resize((256,256),Image.LANCZOS).save('iconos/juego/icono.png')
    T=[16,24,32,48,64,128,256]; L=[]
    for t in T:
        b=io.BytesIO(); (q if t<=48 else g).resize((t,t),Image.LANCZOS).save(b,'PNG'); L.append(b.getvalue())
    o=6+16*len(T); f=open('iconos/juego/Independencia.ico','wb'); f.write(struct.pack('<HHH',0,1,len(T)))
    for t,b in zip(T,L):
        f.write(struct.pack('<BBBBHHII',t%256,t%256,0,0,1,32,len(b),o)); o+=len(b)
    for b in L: f.write(b)
