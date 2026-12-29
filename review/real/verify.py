from pathlib import Path
import csv,hashlib,numpy as np,matplotlib.pyplot as plt
from matplotlib.patches import Rectangle
def read(p):
    with open(p,newline='') as f:return list(csv.DictReader(f))
timings=read('timings.csv'); ctrl=read('control.csv')
assert len(timings)==24 and len(ctrl)==6
tests=read('Before.csv')+read('After.csv')+timings+ctrl
log=read('requests.csv')
used=set()
for t in tests:
    lo,hi=int(t['first']),int(t['last'])
    assert not used.intersection(range(lo,hi+1))
    used.update(range(lo,hi+1))
    assert hi-lo+1==int(t['calls']) and all(r['output'] and float(r['inference_ms'])>0 for r in log[lo-1:hi])
assert all(r['input'] in ('Warm up','Earth') for r in log if int(r['id']) not in used)
print(len(log),'POSTs including',len(log)-len(used),'warmups/probes')
names=['gap','mpg','ship','state','region','character_region']
titles=['Life expectancy','Fuel economy','Titanic survival','US state names','US regions · factor','US regions · text']
colors=['#D55E00','#009E73']
dark='#102D43';blue='#0072B2'
fig,ax=plt.subplots(figsize=(11,5.7))
ax.set(xlim=(0,11),ylim=(0,8.8));ax.axis('off')
def text(x,y,s,c=dark,size=10,b=False,ha='left'):
 ax.text(x,y,s,ha=ha,va='center',fontsize=size,color=c,weight='bold' if b else 'normal')
text(.05,8.48,'When does translation reuse help?',size=18,b=True)
text(.05,7.92,'Each bar shows the share of input rows sent to the local translation model. Counts are actual HTTP requests.',size=10)
text(.05,7.23,'Task',b=True);text(2.85,7.23,'Rows',b=True,ha='right')
for i,v in enumerate(['Before','After']):text(3.3+i*2.95,7.23,v,colors[i],11,True)
text(10.8,7.23,'Reduction',b=True,ha='right')
with open('summary.csv','w') as f:
 w=csv.writer(f);w.writerow(['task','version','n','calls','runs','median_s','q25_s','q75_s','reduction_pct'])
 for j,k in enumerate(names):
  a,b=[Path(k+v+'.csv').read_bytes() for v in ['Before','After']]
  assert a==b
  if j<3:
   images=[Path(k+v+'.png').read_bytes() for v in ['Before','After']]
   assert images[0]==images[1]
   print(k,hashlib.sha256(images[0]).hexdigest())
  y=6.51-j*.93
  if j%2==0:ax.axhspan(y-.41,y+.41,color='#F2F6F8')
  text(.05,y,titles[j],b=True)
  for i,v in enumerate(['Before','After']):
   series=[r for r in timings+ctrl if r['task']==k and r['v']==v]
   assert len(series)==(4 if j<3 else 1)
   n=int(series[0]['records']);calls=int(series[0]['calls']);assert all(int(r['calls'])==calls for r in series)
   times=np.array([float(r['elapsed_s']) for r in series]);q=np.percentile(times,[25,75])
   w.writerow([k,v,n,calls,len(times),np.median(times),*(q if len(times)>1 else ['','']),100*(1-calls/n)])
   if i==0:text(2.85,y,str(n),ha='right')
   x=3.3+i*2.95
   for width,col in [(1,'#DFE9ED'),(calls/n,colors[i])]:ax.add_patch(Rectangle((x,y-.12),2*width,.24,facecolor=col))
   text(x+2.52,y,str(calls),colors[i],11,True,'right')
  text(10.8,y,f'{100*(1-calls/n):.1f}%',blue if calls<n else dark,12,True,'right')
text(.05,.96,'Output check   /   All six paired data tables match. The three paired ggplot images also match byte for byte.',blue,10,True)
text(.05,.43,'The last two rows use the same 50 US states. Only the data type of the region labels changes.',size=9)
for ext in ['png','svg']:fig.savefig('coverage.'+ext,dpi=320,bbox_inches='tight',pad_inches=.16)
