# Random calculations, each worked out by Primer and by PyTorch: the results and every gradient must agree.
#   PYTHON check/against_torch.py CHECK_GRAPH_PROGRAM [HOW MANY]
import json,random,subprocess,sys,tempfile,os,collections
import torch
program,count=sys.argv[1],int(sys.argv[2]) if len(sys.argv)>2 else 3000
torch.set_default_dtype(torch.float64); torch.set_num_threads(1)
used=collections.Counter()

def broken(shape,r):          # a shape that goes together with this one
    s=[1 if r.random()<.3 else d for d in shape]
    return s[r.randint(0,len(s)):] if r.random()<.4 else s

def graph(seed):
    r=random.Random(seed); lines=[]; vals=[]
    def put(name,left=0,right=0,number=0.0,shape=(),numbers=(),val=None):
        val.retain_grad() if val.requires_grad and not val.is_leaf else None
        lines.append(dict(name=name,left=left,right=right,number=number,shape=list(shape),numbers=list(numbers))); vals.append(val); used[name]+=1; return len(vals)-1
    def fresh(shape):
        n=1
        for d in shape: n*=d
        x=[r.gauss(0,1) for _ in range(n)]; v=r.random()<.75
        return put('variable' if v else 'constant',shape=shape,numbers=x,val=torch.tensor(x).reshape(shape).requires_grad_(v))
    fresh([r.randint(1,6) for _ in range(r.randint(0,3))]); fresh([r.randint(1,6),r.randint(1,6)])
    for _ in range(r.randint(3,22)):
        i=r.randrange(len(vals)); a=vals[i]
        if a.abs().max()>30: i=put('tanh',i,val=torch.tanh(a)); a=vals[i]
        op=r.choice(['add','subtract','multiply','divide','matrix_multiply','matrix_multiply','scale','exp','log','tanh','sigmoid','relu','total','total_along','mean','reshape','transpose','same','swap','rows_at','chances','even_out','stacks','stacks'])
        if op in('add','subtract','multiply','divide'):
            fit=[j for j,b in enumerate(vals) if ok(a.shape,b.shape)]
            j=r.choice(fit) if r.random()<.6 else fresh(broken(list(a.shape),r))
            if op=='divide':
                s=put('sigmoid',j,val=torch.sigmoid(vals[j])); one=put('constant',shape=[1],numbers=[.5],val=torch.tensor([.5])); j=put('add',s,one,val=vals[s]+vals[one])
            f={'add':torch.add,'subtract':torch.sub,'multiply':torch.mul,'divide':torch.div}[op]
            if op!='divide' and r.random()<.5 and ok(a.shape,vals[j].shape): i,j=j,i
            put(op,i,j,val=f(vals[i],vals[j]))
        elif op=='same': put('multiply',i,i,val=a*a)
        elif op=='matrix_multiply':
            two=[j for j,b in enumerate(vals) if b.dim()==2]; i=r.choice(two); a=vals[i]
            fit=[j for j in two if vals[j].shape[0]==a.shape[1]]
            j=r.choice(fit) if fit and r.random()<.6 else fresh([a.shape[1],r.randint(1,9)])
            put(op,i,j,val=a@vals[j])
        elif op=='scale': k=r.gauss(0,1); put(op,i,number=k,val=a*k)
        elif op=='exp': t=put('tanh',i,val=torch.tanh(a)); put(op,t,val=torch.exp(vals[t]))
        elif op=='log': t=put('sigmoid',i,val=torch.sigmoid(a)); put(op,t,val=torch.log(vals[t]))
        elif op=='relu' and lines[i]['name']!='relu' and (a.abs()<1e-9).any(): continue   # 0 but for rounding: which side of it is chance
        elif op in('tanh','sigmoid','relu'): put(op,i,val=getattr(torch,op)(a))
        elif op=='total': put(op,i,val=a.sum())
        elif op=='mean': put(op,i,val=a.mean())
        elif op=='total_along' and a.dim(): k=r.randrange(a.dim()); put(op,i,k,val=a.sum(k,keepdim=True))
        elif op=='reshape':
            n=a.numel(); d=r.choice([d for d in range(1,n+1) if n%d==0]); s=r.choice([[d,n//d],[n],[1,d,n//d]]); put(op,i,shape=s,val=a.reshape(s))
        elif op=='transpose' and a.dim()==2: put(op,i,val=a.T)
        elif op=='swap' and a.dim(): s=[r.randrange(a.dim()),r.randrange(a.dim())]; put(op,i,shape=s,val=a.transpose(*s))
        elif op=='rows_at':
            i=r.choice([j for j,b in enumerate(vals) if b.dim()==2]); a=vals[i]; s=[r.randrange(a.shape[0]) for _ in range(r.randint(1,7))]; put(op,i,shape=s,val=a[s])
        elif op=='chances' and a.dim(): put(op,i,val=torch.softmax(a,-1))
        elif op=='even_out' and a.dim(): put(op,i,val=torch.nn.functional.layer_norm(a,a.shape[-1:]))
        elif op=='stacks':
            deep=[j for j,b in enumerate(vals) if b.dim()>2]; i=r.choice(deep) if deep and r.random()<.5 else fresh([r.randint(1,3) for _ in range(r.randint(1,2))]+[r.randint(1,6),r.randint(1,6)]); a=vals[i]
            j=fresh((list(a.shape[:-2]) if r.random()<.6 else [])+[a.shape[-1],r.randint(1,7)]); put('matrix_multiply',i,j,val=a@vals[j])
    # one number that depends on several: the sum of a few totals
    s=None
    for i in r.sample(range(len(vals)),min(4,len(vals)))+[len(vals)-1]:
        t=put('total',i,val=vals[i].sum()); s=t if s is None else put('add',s,t,val=vals[s]+vals[t])
    if vals[s].requires_grad: vals[s].backward()
    return lines,vals

def ok(a,b):
    return all(x==y or x==1 or y==1 for x,y in zip(reversed(a),reversed(b)))
def flat(t): return t.detach().reshape(-1).tolist()
def apart(a,b):               # the largest difference, compared with the size of the numbers
    if len(a)!=len(b): return float('inf')
    return max((abs(x-y)/max(1,abs(x),abs(y)) for x,y in zip(a,b)),default=0)

worst=0; bad=0; compared=0
with tempfile.TemporaryDirectory() as d:
    for start in range(0,count,200):
        made=[graph(seed) for seed in range(start,min(count,start+200))]; paths=[]
        for k,(lines,_) in enumerate(made):
            paths.append(os.path.join(d,f'{k}.json')); json.dump(lines,open(paths[-1],'w'))
        run=subprocess.run([program]+paths,capture_output=True,text=True)
        got=run.stdout.splitlines()
        if run.returncode or len(got)!=len(made): print('stopped in the calculations from',start+len(got),run.stderr[:400]); bad+=1; continue
        for k,((lines,vals),text) in enumerate(zip(made,got)):
            g=json.loads(text); off=apart(g['result'],flat(vals[-1]))
            for v,mine in zip(vals,g['slopes']):
                want=flat(v.grad) if v.requires_grad and v.grad is not None else [0.0]*v.numel()
                off=max(off,apart(mine,want)); compared+=len(want)
            worst=max(worst,off)
            if off>1e-9: bad+=1; print(f'calculation {start+k} is off by {off:.3g}') if bad<6 else None
print(f'{count} calculations, {compared:,} gradients compared: {bad} wrong, the largest difference {worst:.2g}')
print('steps used:',dict(used.most_common()))
sys.exit(bad>0)
