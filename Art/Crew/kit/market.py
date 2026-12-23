import json,urllib.request,urllib.parse,io,sys,time,concurrent.futures as cf
from PIL import Image,ImageDraw
# usage: market.py out.png "query|category|subcat" ...   (catalog search, thumbnails on a sheet)
UA={'User-Agent':'Mozilla/5.0'}
def J(u,body=None):
    for a in range(5):
        try: return json.load(urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=20))
        except urllib.error.HTTPError as e:
            if e.code==429: time.sleep(4*(a+1)); continue
            print('HTTP',e.code,u[:140]); return {}
    return {}
out=sys.argv[1]; rows=[]
for q in sys.argv[2:]:
    kw,types=q.split('|')
    p={'Category':1,'keyword':kw,'limit':30}
    head=types=='head'
    if head: p['creatorName']='Roblox'
    d=J('https://catalog.roblox.com/v1/search/items/details?'+urllib.parse.urlencode(p)).get('data',[])
    if head:
        its=[]
        for x in d:
            for b in x.get('bundledItems') or []:
                if b.get('assetType')==79 or 'Head' in b.get('name',''): its.append((b['id'],x['name'],x.get('creatorName',''),79,x.get('price'))); break
    else: its=[(x['id'],x['name'],x.get('creatorName',''),x.get('assetType'),x.get('price')) for x in d if x.get('itemType')=='Asset' and str(x.get('assetType')) in types.split(',')]
    rows.append((kw+' ['+types+']',its[:20])); time.sleep(1)
ids=[i[0] for r in rows for i in r[1]]
urls={}
for n in range(0,len(ids),50):
    for d in J('https://thumbnails.roblox.com/v1/assets?assetIds=%s&size=150x150&format=Png'%','.join(map(str,ids[n:n+50]))).get('data',[]): urls[d['targetId']]=d.get('imageUrl')
def get(i):
    try: return i,Image.open(io.BytesIO(urllib.request.urlopen(urls[i],timeout=15).read())).convert('RGBA')
    except Exception: return i,None
im=dict(cf.ThreadPoolExecutor(16).map(get,set(ids)))
C=10;H=[24+165*((len(r[1])+C-1)//C) for r in rows]
S=Image.new('RGB',(C*150,sum(H) or 10),(90,96,104));d=ImageDraw.Draw(S);y=0
for (kw,it),h in zip(rows,H):
    d.text((4,y+6),kw,fill='yellow')
    print('##',kw)
    for n,(i,name,cr,t,p) in enumerate(it):
        x=(n%C)*150;yy=y+24+(n//C)*165
        if im.get(i): t2=im[i].resize((148,148));S.paste(t2,(x,yy),t2)
        d.text((x+2,yy+150),f'{n} {i}',fill='white'); print(n,i,name[:50],'|',cr,'|',t,p)
    y+=h
S.save(out)
