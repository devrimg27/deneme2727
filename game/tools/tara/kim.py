import sys,re,glob,os
S=os.environ['S']; sh={}
for p in glob.glob('scripts/*.gdshader')+glob.glob('scripts/*.gdshaderinc'):
    sh[os.path.basename(p)]=set(re.findall(r'(?:uniform|varying)\s+(?:highp |lowp )?\w+\s+(\w+)',open(p).read()))
for i in range(int(sys.argv[1]),int(sys.argv[2])+1):
    f=f"{S}/gld/p{i:05d}.txt"
    if not os.path.exists(f): continue
    t=open(f).read(); u=set(re.findall(r'\bm_(\w+)',t))
    d=[x for x in re.findall(r'^#define (\w+)\s*$',t,re.M)]
    off=[x[8:] for x in d if x.startswith('DISABLE_')]; on=[x for x in d if re.match('USE_INST|MODE_|BASE|ADDIT|USE_LIGHTMAP|USE_MULTI|UNSH|RENDER|ALPHA|USE_SHADOW|LIGHT_TRANS|USE_SUN|USE_DEPTH_F|APPLY|COLOR_USED|SHADOW|VERTEX_L|USE_BONE|USE_OCTM|USE_ADD|DEPTH|MAX_',x)]
    b=sorted(((len(v&u)/max(1,len(v)),len(v&u),k) for k,v in sh.items() if len(v)>1),reverse=True)[:2]
    std='albedo_texture_size' in u
    print(i,'STD' if std else [f"{k}:{r:.2f}({n})" for r,n,k in b if r>.3],'kapalı',' '.join(off).replace('LIGHT_','L'),'|',' '.join(sorted(set(on))), '|', ' '.join(sorted(x for x in u if x in('rim','clearcoat','emission','normal_scale','alpha_scissor_threshold','heightmap_scale','distance_fade_min','detail_mask'))))
