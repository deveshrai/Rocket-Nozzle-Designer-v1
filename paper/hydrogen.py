"""Where the app's LOX / LH2 values come from: chemical equilibrium (Cantera) at a mixture ratio of 6,
the chamber at constant enthalpy and pressure from the liquids, then shifting expansion; and how close
a gas of constant gamma comes to it. Prints the errors in c* and vacuum Isp for each gamma."""
import cantera as ct, numpy as np
from scipy.optimize import brentq
G0=9.80665; Ru=8314.462618
def run(OF,pc,eps):
    g=ct.Solution('h2o2.yaml'); 
    MH,MO=2.016,31.998
    # liquid enthalpies at the boiling point, J/mol (CEA: H2(L) -9012, O2(L) -12979)
    h=(OF/(1+OF)*(-12979/MO)+1/(1+OF)*(-9012/MH))*1000 # J/kg
    g.Y={'O2':OF/(1+OF),'H2':1/(1+OF)}
    g.TP=3000,pc; g.equilibrate('TP'); g.HP=h,pc; g.equilibrate('HP')
    Tc,M,s,h0=g.T,g.mean_molecular_weight,g.s,g.h; gf=g.cp/g.cv; X=g.X
    out=[Tc,M,gf]
    for shift in (True,False):
        def st(p):
            if shift: g.TPX=max(Tc*(p/pc)**.15,600),p,X; g.SP=s,p; g.equilibrate('SP',rtol=1e-9)
            else: g.SPX=s,p,X
            v=np.sqrt(max(2*(h0-g.h),0)); return g.density*v,v
        ps=np.linspace(.5,.62,61)*pc; G=max(st(p)[0] for p in ps); cs=pc/G
        pe=brentq(lambda y:np.log(G/st(np.exp(y))[0]/eps),np.log(pc*2e-4),np.log(pc*.2),xtol=1e-6); pe=np.exp(pe)
        v=st(pe)[1]; out+=[cs,(v+pe*eps/G)/G0,(v+(pe-101325)*eps/G)/G0]
    return out
def model(gm,T,M,pc,eps):
    from math import sqrt
    Gm=sqrt(gm)*(2/(gm+1))**((gm+1)/(2*(gm-1))); cs=sqrt(Ru/M*T)/Gm
    e=lambda r:Gm/(r**(1/gm)*sqrt(2*gm/(gm-1)*(1-r**((gm-1)/gm))))
    r=np.exp(brentq(lambda y:np.log(e(np.exp(y))/eps),np.log(1e-6),np.log(.5)))
    cv=Gm*sqrt(2*gm/(gm-1)*(1-r**((gm-1)/gm)))+r*eps
    return cs,cv*cs/G0,(cv-eps*101325/pc)*cs/G0
cases=[(50e5,10),(50e5,60),(100e5,20),(100e5,60),(200e5,40),(206e5,69),(100e5,150)]
eq=[run(6,p,e) for p,e in cases]
print('equilibrium Tc,M:',[(p/1e5,round(r[0]),round(r[1],2)) for (p,e),r in zip(cases,eq)])
for g in (1.13,1.14,1.15,1.16,1.17,1.18,1.20):
    m=[model(g,3530,13.5,p,e) for p,e in cases]
    print(g,'c*',round(m[0][0]),'c*err%',[round(100*(a[0]/b[3]-1),1) for a,b in zip(m,eq)],'IvacErr%',[round(100*(a[1]/b[4]-1),1) for a,b in zip(m,eq)],'RS25',np.round(m[5][1:],1))
