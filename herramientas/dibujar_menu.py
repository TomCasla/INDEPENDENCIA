# Dibuja los próceres, los Andes y las armas del menú con Blender (Cycles): pip install bpy. dibujar_menu.py <jinetes|andes|armas> <salida.png> <ancho> <muestras>
import bpy, math, sys
from mathutils import Vector, Matrix
cual, sal, ancho, mues = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
bpy.ops.wm.read_factory_settings(use_empty=True)
S = bpy.context.scene

def mat(n, col, metal, rug, ruido=0.0, escala=8, col2=None, estira=(1,1,1)):
    m = bpy.data.materials.new(n); m.use_nodes = True
    t = m.node_tree; b = next(x for x in t.nodes if x.type == 'BSDF_PRINCIPLED')
    b.inputs['Base Color'].default_value = (*col, 1); b.inputs['Metallic'].default_value = metal; b.inputs['Roughness'].default_value = rug
    if col2:
        co = t.nodes.new('ShaderNodeTexCoord'); mp = t.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = estira
        no = t.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value = escala; no.inputs['Detail'].default_value = 9
        ra = t.nodes.new('ShaderNodeValToRGB'); ra.color_ramp.elements[0].color = (*col2, 1); ra.color_ramp.elements[1].color = (*col, 1)
        ra.color_ramp.elements[0].position = .35; ra.color_ramp.elements[1].position = .62
        bu = t.nodes.new('ShaderNodeBump'); bu.inputs['Strength'].default_value = ruido
        t.links.new(co.outputs['Object'], mp.inputs[0]); t.links.new(mp.outputs[0], no.inputs[0])
        t.links.new(no.outputs[0], ra.inputs[0]); t.links.new(ra.outputs[0], b.inputs['Base Color'])
        t.links.new(no.outputs[0], bu.inputs['Height']); t.links.new(bu.outputs[0], b.inputs['Normal'])
    return m
BRONCE = mat('bronce', (.62,.36,.11), 1, .3, .06, 5, (.30,.17,.06))
HIERRO = mat('hierro', (.10,.10,.105), 1, .5, .15, 14, (.05,.045,.045))
ACERO = mat('acero', (.78,.79,.81), 1, .2, .01, 5, (.62,.62,.64))
MADERA = mat('madera', (.20,.085,.035), 0, .5, .2, 4, (.085,.035,.016), (1,9,9))
PINTADA = mat('pintada', (.17,.20,.19), 0, .55, .25, 5, (.09,.10,.095), (1,7,7))
LATON = mat('laton', (.85,.58,.20), 1, .22, .03, 8, (.6,.38,.12))
CUERO = mat('cuero', (.03,.018,.012), 0, .5)
ANIMA = mat('anima', (.004,.004,.004), 0, 1)

def malla(n, v, f, m, liso=True):
    me = bpy.data.meshes.new(n); me.from_pydata(v, [], f); me.update()
    o = bpy.data.objects.new(n, me); S.collection.objects.link(o); me.materials.append(m)
    if liso: 
        for p in me.polygons: p.use_smooth = True
    return o
def torno(perfil, m, mat4=Matrix(), n=96):
    # perfil: [(x, r)] alrededor del eje X
    v = [mat4 @ Vector((x, r*math.cos(a*2*math.pi/n), r*math.sin(a*2*math.pi/n))) for x, r in perfil for a in range(n)]
    f = [(i*n+a, i*n+(a+1)%n, (i+1)*n+(a+1)%n, (i+1)*n+a) for i in range(len(perfil)-1) for a in range(n)]
    o = malla('torno', v, f, m)
    e = o.modifiers.new('e', 'EDGE_SPLIT'); e.split_angle = math.radians(35)
    return o
def caja(a, b, m, mat4=Matrix(), bisel=.008):
    (x0,y0,z0),(x1,y1,z1) = a, b
    v = [mat4 @ Vector(p) for p in [(x0,y0,z0),(x1,y0,z0),(x1,y1,z0),(x0,y1,z0),(x0,y0,z1),(x1,y0,z1),(x1,y1,z1),(x0,y1,z1)]]
    o = malla('caja', v, [(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)], m, False)
    q = o.modifiers.new('b', 'BEVEL'); q.width = bisel; q.segments = 3
    return o
def prisma(pts, y0, y1, m, bisel=.008, mat4=Matrix()):
    n = len(pts)
    v = [mat4 @ Vector((x,y0,z)) for x,z in pts] + [mat4 @ Vector((x,y1,z)) for x,z in pts]
    f = [tuple(range(n)), tuple(range(2*n-1, n-1, -1))] + [(i, i+n, (i+1)%n+n, (i+1)%n) for i in range(n)]
    o = malla('prisma', v, f, m, False)
    import bmesh
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free()
    if bisel: q = o.modifiers.new('b', 'BEVEL'); q.width = bisel; q.segments = 3; q.limit_method='ANGLE'
    return o
def tubo(pts, r, m, cerrado=False):
    c = bpy.data.curves.new('t', 'CURVE'); c.dimensions = '3D'; c.bevel_depth = r; c.bevel_resolution = 6; c.use_fill_caps = True
    s = c.splines.new('NURBS'); s.points.add(len(pts)-1)
    for p, q in zip(s.points, pts): p.co = (*q, 1)
    s.use_endpoint_u = not cerrado; s.use_cyclic_u = cerrado; s.order_u = 3
    o = bpy.data.objects.new('t', c); S.collection.objects.link(o); c.materials.append(m)
    return o

def canon():
    inc = Matrix.Translation((0,0,1.02)) @ Matrix.Rotation(math.radians(-7), 4, 'Y')
    # tubo de bronce: boca hacia +X
    torno([(-.80,0),(-.80,.045),(-.76,.06),(-.72,.045),(-.70,.05),(-.66,.13),(-.62,.165),(-.60,.18),(-.55,.18),(-.54,.165),(-.30,.158),(-.29,.17),(-.25,.17),(-.24,.155),
           (-.02,.148),(-.01,.158),(.03,.158),(.04,.142),(.55,.122),(.86,.108),(.87,.118),(.90,.118),(.91,.108),(.98,.112),(1.05,.135),(1.09,.142),(1.11,.135),(1.115,.066)], BRONCE, inc)
    torno([(1.114,.066),(.7,.066),(.7,0)], ANIMA, inc)
    g = inc @ Matrix.Rotation(math.radians(90), 4, 'Z')
    torno([(-.27,0),(-.27,.05),(-.12,.05),(.12,.05),(.27,.05),(.27,0)], BRONCE, g)
    for x in (-.10, .10):   # asas
        tubo([inc @ Vector(p) for p in [(-.12,x*.6,.13),(-.10,x*.6,.21),(0,x*.6,.225),(.10,x*.6,.21),(.12,x*.6,.13)]], .016, BRONCE)
    # cureña: dos gualderas que bajan hasta el suelo
    for y in (-.235, .175):
        prisma([(.34,.80),(.34,.98),(.10,1.02),(-.10,1.02),(-.45,.93),(-1.0,.62),(-2.15,.10),(-2.35,.02),(-2.30,-.04),(-2.1,-.04),(-1.0,.36),(-.3,.70),(.1,.78)], y, y+.06, PINTADA)
        prisma([(.36,.97),(.12,1.03),(-.12,1.03),(-.45,.945),(-.45,.925),(-.1,1.0),(.1,1.0),(.36,.95)], y-.004, y+.064, HIERRO, .003)
        for x,z in [(.22,.88),(-.25,.85),(-.7,.65),(-1.2,.42),(-1.7,.2)]:
            torno([(-.012,0),(-.012,.022),(.072,.022),(.072,0)], HIERRO, Matrix.Translation((x,y,z)) @ Matrix.Rotation(math.radians(90),4,'Z'), 16)
    for x,z in [(-.55,.68),(-1.3,.30),(-2.05,.04)]: caja((x-.06,-.2,z-.05),(x+.06,.2,z+.06), PINTADA)
    tubo([(-2.2,-.1,.12),(-2.28,-.1,.22),(-2.28,.1,.22),(-2.2,.1,.12)], .014, HIERRO)
    # eje y ruedas
    caja((-.07,-.62,.66),(.07,.62,.80), PINTADA)
    R = .72
    for y in (-.74, .74):
        w = Matrix.Translation((0,y,R)) @ Matrix.Rotation(math.radians(90),4,'Z')
        d = 1 if y>0 else -1
        torno([(-.035,R-.10),(.035,R-.10),(.035,R-.012),(-.035,R-.012),(-.035,R-.10)], PINTADA, w, 128)
        torno([(-.037,R-.014),(.037,R-.014),(.037,R),(-.037,R),(-.037,R-.014)], HIERRO, w, 128)
        torno([(-.17,0),(-.17,.055),(-.13,.075),(-.05,.10),(.05,.10),(.13,.075),(.17,.055),(.17,0)], PINTADA, w)
        for s in (-.135,.135): torno([(s-.015,.06),(s-.015,.082),(s+.015,.082),(s+.015,.06)], HIERRO, w)
        for k in range(12):
            a = w @ Matrix.Rotation(k*math.pi/6 + .13, 4, 'X') @ Matrix.Rotation(math.radians(-90),4,'Y')
            torno([(.08,.030),(.2,.025),(.45,.021),(R-.09,.027)], PINTADA, a, 20)
        for k in range(24):
            a = k*math.pi/12
            torno([(-.040,0),(-.040,.012),(.040,.012),(.040,0)], HIERRO, w @ Matrix.Translation((0,(R-.055)*math.cos(a),(R-.055)*math.sin(a))), 12)
    # balas apiladas
    for i,(x,y,z) in enumerate([(1.0,-.95,.075),(1.15,-.95,.075),(1.3,-.95,.075),(1.075,-.82,.075),(1.225,-.82,.075),(1.15,-.69,.075),(1.075,-.907,.2),(1.225,-.907,.2),(1.15,-.777,.2),(1.15,-.864,.32)]):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=.075, location=(x,y,z)); o=bpy.context.object
        o.data.materials.append(HIERRO); [setattr(p,'use_smooth',True) for p in o.data.polygons]

def fusil(M):
    # largo ~1.5; a lo largo de +Z local, plano XZ
    prisma([(.0,0),(.055,-.01),(.062,.14),(.045,.30),(.030,.40),(.026,.62),(.018,1.36),(-.012,1.36),(-.012,.42),(-.030,.33),(-.055,.18),(-.075,.02)], -.021, .021, MADERA, .011, M)
    torno([(.40,.0),(.40,.0165),(.9,.0135),(1.50,.0115),(1.50,.008),(1.40,.008),(1.40,0)], ACERO, M @ Matrix.Translation((-.013,0,0)) @ Matrix.Rotation(math.radians(-90),4,'Y'), 32)
    for z in (.72,1.05,1.33): torno([(z-.018,.018),(z-.018,.0245),(z+.018,.0245),(z+.018,.018)], LATON, M @ Matrix.Translation((-.002,0,0)) @ Matrix.Rotation(math.radians(-90),4,'Y'), 32)
    caja((-.02,-.028,.36),(.014,-.019,.50), ACERO, M, .003)
    tubo([M @ Vector(p) for p in [(-.01,-.034,.385),(-.04,-.036,.38),(-.062,-.036,.41),(-.045,-.036,.435),(-.03,-.036,.43)]], .0065, ACERO)
    caja((-.055,-.036,.462),(-.02,-.026,.475), ACERO, M, .002)
    tubo([M @ Vector(p) for p in [(.035,0,.33),(.07,0,.36),(.075,0,.43),(.03,0,.47)]], .0055, LATON)
    prisma([(-.078,.0),(.057,-.013),(.058,.012),(-.076,.022)], -.0225,.0225, LATON, .003, M)
    # bayoneta
    torno([(1.42,.0125),(1.42,.0165),(1.50,.0165),(1.50,.0125)], ACERO, M @ Matrix.Translation((-.013,0,0)) @ Matrix.Rotation(math.radians(-90),4,'Y'), 24)
    prisma([(-.004,1.465),(.018,1.468),(.026,1.50),(.024,1.60),(.017,1.97),(.012,1.60),(.010,1.515),(-.004,1.495)], -.006,.006, ACERO, .003, M)

def sable(M):
    n=26; iz=[];de=[]
    for i in range(n):
        t=i/(n-1); z=.14+t*.86; x=.17*t*t; an=.017*(1-.25*t)*(1 if t<.9 else (1-t)/.1)
        iz.append((x-an,z)); de.append((x+an+.001,z))
    prisma(iz+de[::-1], -.0035,.0035, ACERO, .0025, M)
    torno([(-.02,0),(-.02,.017),(0,.02),(.06,.0175),(.12,.016),(.13,.016)], CUERO, M @ Matrix.Rotation(math.radians(-90),4,'Y'), 24)
    for k in range(9): torno([(.008+k*.012,.0165),(.011+k*.012,.0205),(.014+k*.012,.0165)], LATON, M @ Matrix.Rotation(math.radians(-90),4,'Y'), 24)
    torno([(-.035,0),(-.033,.014),(-.02,.021),(-.005,.02)], LATON, M @ Matrix.Rotation(math.radians(-90),4,'Y'), 24)
    tubo([M @ Vector(p) for p in [(-.005,0,-.03),(.05,0,-.015),(.075,0,.05),(.062,0,.11),(.02,0,.135),(-.035,0,.138),(-.05,0,.125)]], .0062, LATON)

def luz(loc, r, e, tam, col):
    l=bpy.data.lights.new('l','AREA'); l.energy=e; l.size=tam; l.color=col
    o=bpy.data.objects.new('l',l); o.location=loc; S.collection.objects.link(o)
    o.rotation_euler=(Vector(r)-Vector(loc)).to_track_quat('-Z','Y').to_euler()
cd=bpy.data.cameras.new('c'); cam=bpy.data.objects.new('c',cd); S.collection.objects.link(cam); S.camera=cam
def mira(loc, a, lente):
    cam.location=loc; cam.rotation_euler=(Vector(a)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); cd.lens=lente

# --- Próceres a caballo ---
AZUL=mat('azul',(.022,.045,.13),0,.75,.1,14,(.012,.025,.075)); BLANCO=mat('blanco',(.62,.58,.50),0,.8,.05,10,(.45,.41,.34))
ROJO=mat('rojo',(.42,.03,.025),0,.75,.1,10,(.24,.015,.015)); PIEL=mat('piel',(.50,.27,.17),0,.6); PELO=mat('pelo',(.02,.013,.01),0,.7)
NEGRO=mat('negro',(.012,.011,.012),0,.5); FIELTRO=mat('fieltro',(.10,.06,.035),0,.9); PONCHO=mat('poncho',(.36,.03,.025),0,.9,.2,16,(.2,.012,.012),(1,1,.3))
def pelaje(n,a,b): return mat(n,a,0,.62,.10,7,b,(1,1,.4))
def cuerpo(partes, m, M, vox=.017, suave=6):
    # partes: listas de (x,y,z,r); se unen en una sola malla
    import bmesh
    bm=bmesh.new()
    for p in partes:
        for i,q in enumerate(p):
            bmesh.ops.create_uvsphere(bm,u_segments=20,v_segments=12,radius=q[3],matrix=Matrix.Translation(q[:3]))
            if i:
                a,b=Vector(p[i-1][:3]),Vector(q[:3]); d=b-a
                if d.length<1e-4: continue
                T=Matrix.Translation((a+b)/2) @ d.to_track_quat('Z','Y').to_matrix().to_4x4()
                bmesh.ops.create_cone(bm,cap_ends=True,segments=20,radius1=p[i-1][3],radius2=q[3],depth=d.length,matrix=T)
    me=bpy.data.meshes.new('c'); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new('c',me); S.collection.objects.link(o); me.materials.append(m); o.matrix_world=M
    r=o.modifiers.new('r','REMESH'); r.mode='VOXEL'; r.voxel_size=vox; r.use_smooth_shade=True
    if suave: k=o.modifiers.new('s','SMOOTH'); k.factor=.5; k.iterations=suave
    return o
def mechon(n, base, dirn, largo, r, m, M, sem=1):
    import random; rr=random.Random(sem)
    for i in range(n):
        t=i/max(1,n-1); b=base(t); d=dirn(t); j=lambda e: rr.uniform(-e,e)
        pts=[]
        for k in range(5):
            u=k/4; pts.append(M @ Vector((b[0]+d[0]*largo*u+j(.03)*u, b[1]+d[1]*largo*u+j(.05), b[2]+d[2]*largo*u-.10*u*u*largo+j(.02)*u)))
        o=tubo(pts,r,m); o.data.taper_object=None
        for k,q in enumerate(o.data.splines[0].points): q.radius=1-.8*(k/4)
def caballo(M, m, crin, alza=0.0, paso=0):
    pv=Vector((-.62,0,1.30)); A=Matrix.Translation(pv) @ Matrix.Rotation(-math.radians(alza),4,'Y') @ Matrix.Translation(-pv)
    U=lambda l:[(*(A @ Vector(q[:3])),q[3]) for q in l]
    g=.10 if alza else 0
    P=[U([(-.70,0,1.38,.25),(-.35,0,1.30,.27),(.05,0,1.27,.285),(.42,0,1.33,.27),(.56,0,1.36,.22)]),
       U([(.48,0,1.42,.22),(.72,0,1.66,.165),(.90,0,1.92,.125),(1.0,0,2.10,.10)]),
       U([(.98,0,2.11,.10),(1.12,0,2.02,.105),(1.28,0,1.85,.075),(1.42,0,1.70,.062),(1.45,0,1.66,.055)]),
       U([(1.05,0,1.98,.09),(1.22,0,1.84,.06)])]
    for s in (-1,1):
        P.append(U([(.99,s*.055,2.17,.03),(1.0,s*.07,2.29,.012)]))
        if alza:
            P.append([(*(A @ Vector((-.62,s*.13,1.30)))[:],.20),(-.42,s*.17,.98,.135),(-.80-.05*s,s*.17,.55,.066),(-.62-.05*s,s*.17,.17,.045),(-.55-.05*s,s*.17,.05,.06)])
            k=.12*s
            P.append(U([(.46,s*.15,1.18,.16),(.78,s*.16,.98+k,.075),(.62,s*.16,.66+k,.05),(.52,s*.16,.56+k,.055)]))
        else:
            d=paso*s
            P.append([(-.66,s*.13,1.28,.20),(-.50+d*.5,s*.16,.96,.13),(-.78+d*.8,s*.15,.55,.066),(-.70+d*.9,s*.15,.17,.045),(-.63+d*.9,s*.15,.05,.06)])
            if s*paso>0: P.append([(.46,s*.15,1.18,.16),(.74,s*.15,.82,.07),(.66,s*.15,.46,.045),(.60,s*.15,.36,.055)])
            else: P.append([(.46,s*.15,1.18,.16),(.50,s*.15,.64,.066),(.48,s*.15,.18,.044),(.54,s*.15,.05,.06)])
    cuerpo(P,m,M)
    MA=M @ A
    mechon(46,lambda t:(.55+.46*t,0,1.62+.60*t),lambda t:(-.55,.25*math.sin(t*40),-.35),.34,.022,crin,MA,3)
    mechon(8,lambda t:(1.02+.03*t,0,2.2),lambda t:(.5,.1*math.sin(t*9),-.6),.2,.016,crin,MA,4)
    mechon(34,lambda t:(-.92,.03*math.sin(t*30),1.48),lambda t:(-.55-.25*t,.12*math.sin(t*50),-.75+.2*t),.85,.026,crin,MA,5)
    # montura y riendas
    cuerpo([[(-.28,0,1.58,.05),(.0,0,1.545,.06),(.24,0,1.60,.05)]]+[[(-.2,s*.12,1.50,.08),(.2,s*.12,1.50,.08)] for s in(-1,1)],CUERO,MA,.02)
    for s in (-1,1):
        tubo([MA @ Vector(q) for q in [(1.36,s*.075,1.74),(.95,s*.17,1.75),(.6,s*.18,1.82),(.36,s*.04,1.92)]],.010,CUERO)
        tubo([MA @ Vector(q) for q in [(1.0,s*.105,2.13),(1.2,s*.10,1.93),(1.36,s*.075,1.74)]],.011,CUERO)
    tubo([MA @ Vector(q) for q in [(1.36,-.08,1.76),(1.41,0,1.82),(1.36,.08,1.76)]],.011,CUERO)
    return MA
def bicornio(M, trav=False):
    n=20; ar=[(-.27+.54*i/n, .015+.155*math.sin(math.pi*i/n)**.7) for i in range(n+1)]; ab=[(-.27+.54*i/n, -.035*math.sin(math.pi*i/n)) for i in range(n+1)]
    T=M @ (Matrix.Rotation(math.radians(90),4,'Z') if trav else Matrix())
    prisma(ar+ab[::-1][1:-1],-.085,-.055,NEGRO,.008,T); prisma(ar+ab[::-1][1:-1],.055,.085,NEGRO,.008,T)
    cuerpo([[(-.1,0,.03,.09),(.1,0,.03,.09)]],NEGRO,T,.02)
    tubo([T @ Vector((x,-.088,z)) for x,z in ar],.007,LATON)
    torno([(0,0),(0,.03),(.01,.03),(.01,0)],LATON,T @ Matrix.Translation((.07,-.085,.07)) @ Matrix.Rotation(math.radians(-90),4,'Z'),20)
def jinete(MA, quien, inclina=0.0):
    MR=MA @ Matrix.Translation((0,0,1.62)) @ Matrix.Rotation(math.radians(inclina),4,'Y') @ Matrix.Translation((0,0,-1.62))
    g=quien=='guemes'; casaca=ROJO if g else AZUL
    cuerpo([[(0,0,1.70,.165),(.01,0,1.92,.155),(.0,0,2.14,.175)],[(0,-.15,2.22,.085),(0,.15,2.22,.085)],[(.01,0,2.26,.075),(.02,0,2.34,.065)]],casaca,MR,.016)
    for s in (-1,1):
        cuerpo([[(.0,s*.12,1.66,.125),(.33,s*.30,1.44,.095)],[(.33,s*.30,1.44,.092),(.24,s*.33,1.18,.075)]],BLANCO,MR,.016)
        cuerpo([[(.29,s*.325,1.26,.083),(.20,s*.34,1.05,.07),(.14,s*.345,.88,.052),(.30,s*.35,.82,.042)]],NEGRO,MR,.014)
    # faldones
    if not g:
        for s in(-1,1): cuerpo([[(-.10,s*.10,1.74,.09),(-.30,s*.17,1.56,.06),(-.48,s*.20,1.36,.04)]],AZUL,MR,.016)
        tubo([MR @ Vector(q) for q in [(.02,-.17,2.24),(.17,-.08,2.05),(.165,.08,1.86),(.05,.17,1.76)]],.022,BLANCO if quien=='belgrano' else ROJO)
        for s in(-1,1): torno([(-.015,0),(-.015,.095),(.012,.085),(.02,0)],LATON,MR @ Matrix.Translation((0,s*.19,2.295)) @ Matrix.Rotation(math.radians(-90),4,'Y'),24)
        cuerpo([[(0,0,1.76,.172),(0,0,1.80,.172)]],ROJO if quien=='sanmartin' else BLANCO,MR,.016)
        for k in range(6): torno([(0,0),(0,.013),(.01,.01),(.012,0)],LATON,MR @ Matrix.Translation((.165,-.05,1.9+k*.05)),12)
    # cabeza
    cuerpo([[(.035,0,2.46,.103),(.045,0,2.40,.088),(.075,0,2.36,.06)],[(.135,0,2.44,.018),(.155,0,2.41,.017)],[(.02,0,2.30,.06),(.03,0,2.38,.065)]],PIEL,MR,.009,3)
    pel=[[(-.02,0,2.48,.105),(-.03,0,2.42,.09)]]+[[(.03,s*.088,2.45,.025),(.045,s*.082,2.37,.02)] for s in(-1,1)]
    if g: pel+=[[(.10,s*.05,2.345,.032),(.05,s*.08,2.38,.03)] for s in(-1,1)]+[[(.115,0,2.325,.04),(.10,0,2.29,.03)],[(.145,-.03,2.392,.012),(.145,.03,2.392,.012)]]
    cuerpo(pel,PELO,MR,.009,2)
    if g:
        T=MR @ Matrix.Translation((.02,0,2.53)) @ Matrix.Rotation(math.radians(-6),4,'Y') @ Matrix.Rotation(math.radians(-90),4,'Y')
        torno([(-.008,.0),(-.004,.22),(.006,.225),(.012,.115),(.10,.105),(.125,.08),(.13,0)],FIELTRO,T); torno([(.014,.118),(.045,.115)],ROJO,T)
        # poncho sobre los hombros, con vuelo
        n=48;fil=9;v=[];f=[]
        for i in range(fil):
            t=i/(fil-1)
            for k in range(n):
                a=2*math.pi*k/n; r=.09+.40*t**.8+.035*t*math.sin(a*7+1)
                v.append((r*math.cos(a)*(.95 if math.cos(a)>0 else 1.25)-.02-.10*t*t, r*math.sin(a)*1.0, 2.30-.10*t-.62*t**1.7*(1-.18*abs(math.cos(a)))+.02*math.sin(a*5)*t))
        f=[(i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k) for i in range(fil-1) for k in range(n)]
        o=malla('poncho',[MR @ Vector(q) for q in v],f,PONCHO); q=o.modifiers.new('s','SOLIDIFY'); q.thickness=.015; q=o.modifiers.new('u','SUBSURF'); q.levels=q.render_levels=1
    else: bicornio(MR @ Matrix.Translation((.02,0,2.545)) @ Matrix.Rotation(math.radians(-7),4,'Y'))
    # brazos
    iz=[(0,.21,2.21,.075),(.06,.30,1.96,.062),(.34,.08,1.90,.045)]
    der={'sanmartin':[(0,-.21,2.22,.078),(.24,-.30,2.38,.062),(.46,-.27,2.60,.046)],'belgrano':[(0,-.21,2.21,.078),(.14,-.36,2.0,.062),(.30,-.30,2.12,.046)],
         'guemes':[(0,-.21,2.22,.078),(.30,-.28,2.24,.062),(.55,-.26,2.38,.046)]}[quien]
    for b in (iz,der): cuerpo([b],casaca,MR,.012); e=b[-1]; cuerpo([[(e[0],e[1],e[2],.05),(e[0]+.05,e[1],e[2]+.03,.045)]],PIEL if g else BLANCO,MR,.012)
    e=der[-1]; mano=MR @ Matrix.Translation((e[0]+.05,e[1],e[2]+.03))
    if quien=='sanmartin': sable(mano @ Matrix.Rotation(math.radians(28),4,'Y') @ Matrix.Translation((0,0,-.05)))
    if quien=='guemes': sable(mano @ Matrix.Rotation(math.radians(62),4,'Y') @ Matrix.Translation((0,0,-.05)))
    if quien=='belgrano':
        T=mano @ Matrix.Rotation(math.radians(-90),4,'Y')
        torno([(-.85,.0),(-.85,.02),(2.35,.017),(2.35,0)],MADERA,T,20); torno([(2.34,.0),(2.34,.02),(2.40,.035),(2.55,0)],LATON,T,20)
        for z in (2.30,1.20): print('ASTA',z,[round(c,4) for c in (T @ Vector((z,0,0)))],flush=True); ASTA.append(T @ Vector((z,0,0)))
ASTA=[]
def loma():
    import random; from mathutils import noise
    nx,ny=420,190; v=[];f=[]
    for j in range(ny):
        for i in range(nx):
            x=-11+22*i/(nx-1); y=-7+11*j/(ny-1)
            z=.16*noise.fractal(Vector((x*.6,y*.6,3)),1,2,6)+.05*noise.fractal(Vector((x*3,y*3,1)),1,2,5)
            d=min(math.hypot(x-c[0],y-c[1]) for c in SITIOS+[CANON]); z*=min(1,.15+max(0,d-.8)*.8); z-=.05*max(0,y-1.6)**2+.10*max(0,-y-2.2)
            v.append((x,y,z))
    f=[(j*nx+i,j*nx+i+1,(j+1)*nx+i+1,(j+1)*nx+i) for j in range(ny-1) for i in range(nx-1)]
    malla('loma',v,f,mat('tierra',(.13,.085,.045),0,.95,.5,7,(.055,.04,.022)))
    r=random.Random(7); PASTO=mat('pasto',(.24,.17,.06),0,.8)
    vs=[];fs=[]
    for k in range(16000):
        i=r.randrange(nx*ny); x,y,z=v[i]; x+=r.uniform(-.03,.03)
        for h in range(3):
            a=r.uniform(0,6.28); l=r.uniform(.05,.2); w=.006; dx,dy=math.cos(a),math.sin(a); n=len(vs)
            vs+=[(x-dy*w,y+dx*w,z-.01),(x+dy*w,y-dx*w,z-.01),(x+dx*l*.6+.04,y+dy*l*.6,z+l)]; fs.append((n,n+1,n+2))
    malla('pasto',vs,fs,PASTO,False)
    P=mat('piedra',(.17,.14,.12),0,.9,.4,6,(.08,.065,.055))
    for k in range(110):
        x,y,z=v[r.randrange(nx*ny)]; s=r.uniform(.04,.17)
        if min(math.hypot(x-c[0],y-c[1]) for c in SITIOS)<1.1: continue
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3,radius=s,location=(x,y,z)); o=bpy.context.object; o.scale=(1.3,1,.65); o.data.materials.append(P)
        for q in o.data.vertices: q.co*=1+.35*noise.noise(q.co*(1.2/s)+Vector((k,0,0)))
SITIOS=[(-1.95,.45),(.15,.0),(2.1,.75)]
CANON=(2.72,-1.95)
def tropa():
    # Columna de infantería lejana, con bayonetas, para el fondo
    import random; r=random.Random(3)
    for k in range(120):
        x=-19+38*r.random(); y=r.choice([0,.9,1.8,2.7])+r.uniform(-.1,.1); z=0
        M=Matrix.Translation((x,y,z)); a=r.uniform(-.1,.1)
        Z=M @ Matrix.Rotation(math.radians(-90),4,'Y')
        for q in (-.13,.13): torno([(0,.07),(.8,.10),(.95,.09)],NEGRO,M @ Matrix.Translation((q*r.uniform(.6,1.4),0,0)) @ Matrix.Rotation(math.radians(-90)+q*.35,4,'Y'),8)
        torno([(.80,0),(.82,.20),(1.05,.17),(1.40,.24),(1.50,.10),(1.56,.07),(1.62,.11),(1.74,.10),(1.76,.13),(2.02,.15),(2.02,0)],AZUL,Z,10)
        torno([(.9,.03),(2.35,.03),(2.9,.012)],ACERO,M @ Matrix.Translation((.18,0,0)) @ Matrix.Rotation(math.radians(-90)+a,4,'Y'),6)
if cual=='jinetes':
    loma()
    G=lambda i,g: Matrix.Translation((*SITIOS[i],0)) @ Matrix.Rotation(math.radians(g),4,'Z')
    h=caballo(G(0,-22),pelaje('zaino',(.13,.05,.022),(.06,.022,.011)),PELO,0,.18); jinete(h,'belgrano')
    h=caballo(G(1,-30),pelaje('blanco2',(.60,.55,.48),(.42,.38,.33)),mat('crin',(.55,.5,.43),0,.7),30); jinete(h,'sanmartin',18)
    h=caballo(G(2,-34),pelaje('oscuro',(.055,.035,.026),(.025,.016,.012)),PELO,0,-.18); jinete(h,'guemes')
    n0=set(bpy.data.objects); canon(); bpy.context.view_layer.update()
    for o in set(bpy.data.objects)-n0: o.matrix_world=Matrix.Translation((*CANON,.0)) @ Matrix.Rotation(math.radians(-14),4,'Z') @ Matrix.Scale(.92,4) @ o.matrix_world
    mira((-1.05,-12.2,.95),(-1.05,0,1.98),36)
    luz((-4,8,4.5),(0,0,1.6),4200,2,(1,.60,.27)); luz((6,7,4),(1,0,1.6),2300,2.5,(1,.52,.24)); luz((-6,-7,6),(0,0,1.5),520,2.5,(1,.82,.62)); luz((5,-8,1.5),(0,0,1.4),110,5,(.5,.65,1))
    S.render.resolution_x=ancho; S.render.resolution_y=int(ancho*.5625)
    from bpy_extras.object_utils import world_to_camera_view as wv
    bpy.context.view_layer.update()
    for p in ASTA: q=wv(S,cam,p); print('PANTALLA',round(q.x,4),round(1-q.y,4),flush=True)
elif cual=='andes':
    import numpy as np
    from mathutils import noise
    def sierra(y,ancho_,alto,sem,nieve,oscuro,base,prof):
        nx,ny=520,130; v=[];col=[]
        for j in range(ny):
            t=j/(ny-1)
            for i in range(nx):
                x=(i/(nx-1)-.5)*ancho_; yy=y+t*prof
                p=Vector((x/ancho_*7+sem,t*prof/ancho_*7,sem))
                h=noise.ridged_multi_fractal(p,1,2.1,7,1,2)*.34+noise.fractal(p*3,1,2,6)*.10
                en=math.sin(math.pi*min(1,t*1.15))**.8; z=base+alto*h*en
                v.append((x,yy,z))
        f=[(j*nx+i,j*nx+i+1,(j+1)*nx+i+1,(j+1)*nx+i) for j in range(ny-1) for i in range(nx-1)]
        m=bpy.data.materials.new('s'); m.use_nodes=True; T=m.node_tree; L=T.links.new; N=T.nodes.new
        b=next(q for q in T.nodes if q.type=='BSDF_PRINCIPLED'); b.inputs['Roughness'].default_value=1
        ge=N('ShaderNodeNewGeometry'); se=N('ShaderNodeSeparateXYZ'); L(ge.outputs['Position'],se.inputs[0]); sn=N('ShaderNodeSeparateXYZ'); L(ge.outputs['Normal'],sn.inputs[0])
        no=N('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=.05; no.inputs['Detail'].default_value=10; L(ge.outputs['Position'],no.inputs[0])
        def ma(op,a,b_):
            q=N('ShaderNodeMath'); q.operation=op
            for k,w_ in enumerate((a,b_)):
                if isinstance(w_,(int,float)): q.inputs[k].default_value=w_
                else: L(w_,q.inputs[k])
            return q.outputs[0]
        hh=ma('ADD',ma('MULTIPLY',ma('SUBTRACT',se.outputs[2],nieve),6/alto),ma('MULTIPLY',ma('SUBTRACT',no.outputs[0],.5),3)); hh=ma('ADD',hh,ma('MULTIPLY',ma('SUBTRACT',sn.outputs[2],.55),3))
        q=N('ShaderNodeMix'); q.data_type='RGBA'; q.clamp_factor=True; L(hh,q.inputs[0]); q.inputs[6].default_value=(*oscuro,1); q.inputs[7].default_value=(.75,.74,.78,1); L(q.outputs[2],b.inputs['Base Color'])
        malla('sierra',v,f,m,True)
    sierra(900,1900,560,3.1,170,(.17,.13,.12),-20,700); sierra(480,1100,150,8.4,170,(.13,.085,.06),-14,260); sierra(150,520,24,15.2,900,(.11,.08,.04),-4,130)
    bpy.ops.mesh.primitive_plane_add(size=3000,location=(0,1000,-3.0)); bpy.context.object.data.materials.append(mat('valle',(.16,.11,.05),0,1,0,.02,(.09,.065,.03)))
    n0=set(bpy.data.objects); tropa()
    for o in set(bpy.data.objects)-n0: o.matrix_world=Matrix.Translation((12,72,-3.0)) @ Matrix.Scale(1.45,4) @ o.matrix_world
    mira((0,0,2),(0,100,11),30); cd.clip_end=5000
    sol=bpy.data.lights.new('s','SUN'); sol.energy=4.2; sol.angle=.02; sol.color=(1,.62,.34); o=bpy.data.objects.new('s',sol); S.collection.objects.link(o); o.rotation_euler=(Vector((-.85,-.12,-.33))).to_track_quat('-Z','Y').to_euler()
    S.render.resolution_x=ancho; S.render.resolution_y=int(ancho*.5625)
    S.view_layers[0].use_pass_mist=True
elif cual=='canon':
    canon(); mira((3.9,-4.6,1.15),(-.32,-.05,.62),62)
    luz((3,-4,5),(0,0,.6),420,2.5,(1,.86,.66)); luz((-4,3,3.5),(0,0,.7),700,2,(1,.55,.25)); luz((-3,-5,1.5),(0,0,.5),90,4,(.55,.7,1))
    S.render.resolution_x=ancho; S.render.resolution_y=int(ancho*.62)
else:
    R=lambda g: Matrix.Rotation(math.radians(g),4,'Y')
    for s,y in ((1,0),(-1,.06)):
        fusil(Matrix.Translation((0,y,1.0)) @ R(s*38) @ Matrix.Scale(-s,4,(1,0,0)) @ Matrix.Translation((0,0,-.95)))
    for s,y in ((1,-.05),(-1,-.09)):
        sable(Matrix.Translation((0,y,.72)) @ R(s*62) @ Matrix.Scale(-s,4,(1,0,0)) @ Matrix.Translation((0,0,-.5)))
    cd.type='ORTHO'; cd.ortho_scale=1.75; mira((0,-5,.98),(0,0,.98),50)
    luz((-1.5,-3,3.5),(0,0,1),160,1.2,(1,.88,.7)); luz((2.5,-1.5,1.5),(0,0,1),90,1,(1,.6,.3)); luz((0,-4,-1),(0,0,1),30,3,(.6,.75,1))
    S.render.resolution_x=ancho; S.render.resolution_y=int(ancho*.98)
w=bpy.data.worlds.new('w'); S.world=w; w.use_nodes=True
bg=next((x for x in w.node_tree.nodes if x.type=='BACKGROUND'),None)
if bg: bg.inputs[0].default_value=(.35,.27,.2,1); bg.inputs[1].default_value=.35
S.render.engine='CYCLES'; S.cycles.samples=mues; S.cycles.use_denoising=True
S.render.film_transparent=True; S.view_settings.view_transform='AgX'; S.view_settings.look='AgX - Medium High Contrast'
S.render.image_settings.file_format='PNG'; S.render.image_settings.color_mode='RGBA'; S.render.filepath=sal
bpy.ops.render.render(write_still=True)
