#!/usr/bin/env python3
"""Validate the minimal v1 interchange profile, without executing package data."""
import json, math, re, sys, zipfile, stat
from pathlib import Path, PurePosixPath
from datetime import datetime

FILES = ('manifest.json','tokens.json','components.json','overrides.json','changes.json')
OPTIONAL = ('rendered.json','semantic-changes.json','diagnostics.json')
ID = re.compile(r'[a-z][a-z0-9_-]*(?:\.[a-z][a-z0-9_-]*)*\Z')
TYPES = {'color','dimension','number','boolean','string'}
LIMIT = 8 * 1024 * 1024

def require(ok, msg):
    if not ok: raise ValueError(msg)

def obj(x, msg):
    require(isinstance(x, dict), msg); return x

def keys(x, required, optional=()):
    obj(x, 'expected object'); require(set(required) <= x.keys() <= set(required)|set(optional), f'invalid fields: {list(x)}')

def pairs(items):
    out = {}
    for k,v in items:
        require(k not in out, f'duplicate JSON key: {k}'); out[k]=v
    return out

def parse(raw):
    return json.loads(raw.decode('utf-8'), object_pairs_hook=pairs, parse_constant=lambda s: (_ for _ in ()).throw(ValueError(f'invalid number: {s}')))

def load(path):
    path=Path(path)
    if path.is_dir():
        result={}
        for f in FILES:
            p=path/f; require(p.is_file() and not p.is_symlink() and p.stat().st_size<=LIMIT, f'invalid file: {f}'); result[f]=parse(p.read_bytes())
        for f in OPTIONAL:
            p=path/f
            if p.exists():
                require(p.is_file() and not p.is_symlink() and p.stat().st_size<=LIMIT,f'invalid file: {f}')
                result[f]=parse(p.read_bytes())
        return result
    with zipfile.ZipFile(path) as z:
        names=set(); total=0
        for i in z.infolist():
            p=PurePosixPath(i.filename); total+=i.file_size
            require(not p.is_absolute() and '..' not in p.parts and '\\' not in i.filename and ':' not in i.filename and not stat.S_ISLNK(i.external_attr>>16), 'unsafe ZIP path')
            require(i.filename not in names and total<=64*1024*1024 and i.file_size<=LIMIT, 'ZIP duplicate or excessive size'); names.add(i.filename)
            require(i.filename in FILES+OPTIONAL or i.filename=='preview/' or (i.filename.startswith('preview/') and p.suffix.lower() in {'.png','.jpg','.jpeg','.webp'}), 'unexpected ZIP member')
        require(set(FILES)<=names,'missing files')
        return {f:parse(z.read(f)) for f in FILES+OPTIONAL if f in names}

def idok(s): return isinstance(s,str) and ID.fullmatch(s) is not None

def valid_value(t,v):
    if t=='color': return isinstance(v,str) and re.fullmatch(r'#[0-9A-Fa-f]{6}(?:[0-9A-Fa-f]{2})?',v) is not None
    if t in ('dimension','number'): return type(v) in (int,float) and math.isfinite(v) and (t!='dimension' or v>=0)
    if t=='boolean': return type(v) is bool
    return isinstance(v,str) and len(v)<=4096

def validate(d):
    m=d['manifest.json']; keys(m,('schemaVersion','appId','platform','appVersion','baselineId','exportedAt'))
    require(m['schemaVersion']=='1.0.0' and m['platform'] in ('ios','pwa'),'unsupported schema or platform')
    require(idok(m['appId']) and isinstance(m['appVersion'],str) and re.fullmatch(r'\d+\.\d+\.\d+(?:[-+][A-Za-z0-9.+-]+)?',m['appVersion']), 'invalid app identity/version')
    require(isinstance(m['baselineId'],str) and bool(m['baselineId'].strip()),'missing baseline')
    require(isinstance(m['exportedAt'],str) and m['exportedAt'].endswith('Z'),'expected UTC timestamp'); datetime.fromisoformat(m['exportedAt'][:-1]+'+00:00')
    ts=obj(d['tokens.json'],'tokens map required')
    for i,t in ts.items():
        require(idok(i),'invalid token ID'); keys(t,('type','label','default'),('modes',)); require(t['type'] in TYPES and isinstance(t['label'],str),'invalid token type/label')
        modes=obj(t.get('modes',{}),'invalid modes'); require(modes.keys() <= {'light','dark'}, 'invalid mode')
    def binding(b,t):
        obj(b,'binding object required'); require(set(b) in ({'value'},{'ref'}),'binding must have exactly value or ref')
        if 'ref' in b: require(isinstance(b['ref'],str) and b['ref'] in ts and ts[b['ref']]['type']==t,f'missing or incompatible reference: {b}')
        else: require(valid_value(t,b['value']),f'invalid {t}: {b}')
    for t in ts.values():
        for b in [t['default'],*t.get('modes',{}).values()]: binding(b,t['type'])
    for mode in ('default','light','dark'):
        done=set()
        def visit(i,trail):
            require(i not in trail,f'cycle ({mode}): {i}')
            if i in done:return
            t=ts[i]; b=t.get('modes',{}).get(mode,t['default'])
            if 'ref' in b: visit(b['ref'],trail|{i})
            done.add(i)
        for i in ts: visit(i,set())
    c=d['components.json']; keys(c,('components','variants','screens','elements'))
    comps,variants,screens,elements=[obj(c[k],k) for k in ('components','variants','screens','elements')]
    for group in (comps,variants,screens,elements):
        require(all(idok(i) for i in group),'invalid registry ID')
    for i,comp in comps.items():
        keys(comp,('label','properties')); require(isinstance(comp['label'],str),'invalid component label')
        for prop,p in obj(comp['properties'],'properties map').items():
            require(idok(prop),'invalid property ID'); keys(p,('type','binding')); require(p['type'] in TYPES,'unknown property type'); binding(p['binding'],p['type'])
    def prop_type(comp,prop):
        require(isinstance(comp,str) and comp in comps and isinstance(prop,str) and prop in comps[comp]['properties'],'unknown component/property')
        return comps[comp]['properties'][prop]['type']
    for i,v in variants.items():
        keys(v,('component','label','properties')); require(v['component'] in comps and isinstance(v['label'],str),'invalid variant')
        for p,b in obj(v['properties'],'variant properties').items(): binding(b,prop_type(v['component'],p))
    for s in screens.values():
        keys(s,('label',)); require(isinstance(s['label'],str),'invalid screen')
    for e in elements.values():
        keys(e,('screen','component','label'),('variant',)); require(e['screen'] in screens and e['component'] in comps and isinstance(e['label'],str),'invalid element')
        if 'variant' in e: require(e['variant'] in variants and variants[e['variant']]['component']==e['component'],'invalid element variant')
    overrides=d['overrides.json']; require(isinstance(overrides,list),'overrides array required'); seen=set()
    for o in overrides:
        keys(o,('scope','target','property','binding'),('component','variant'))
        if o['scope']=='element':
            require(o['target'] in elements and 'component' not in o and 'variant' not in o,'invalid local override'); comp=elements[o['target']]['component']
        else:
            require(o['scope']=='screen' and o['target'] in screens and o.get('component') in comps,'invalid screen override'); comp=o['component']
            if 'variant' in o: require(o['variant'] in variants and variants[o['variant']]['component']==comp,'invalid screen variant')
        k=(o['scope'],o['target'],o.get('component'),o.get('variant'),o['property']); require(k not in seen,'duplicate override'); seen.add(k); binding(o['binding'],prop_type(comp,o['property']))
    history=d['changes.json']; require(isinstance(history,list),'history array required'); seen=set()
    for tx in history:
        keys(tx,('id','at','changes')); require(idok(tx['id']) and tx['id'] not in seen,'invalid transaction ID'); seen.add(tx['id'])
        require(isinstance(tx['at'],str) and tx['at'].endswith('Z'),'invalid transaction time'); datetime.fromisoformat(tx['at'][:-1]+'+00:00')
        require(isinstance(tx['changes'],list) and len(tx['changes'])>0,'empty transaction')
        for change in tx['changes']:
            keys(change,('file','path','op','before','after')); require(change['file'] in FILES[1:4] and change['op'] in ('add','remove','replace') and isinstance(change['path'],str) and change['path'].startswith('/') and not re.search(r'~(?![01])',change['path']),'invalid change operation')
            require(change['op']!='add' or change['before'] is None,'add before must be null'); require(change['op']!='remove' or change['after'] is None,'remove after must be null')
    if 'rendered.json' in d:
        report=d['rendered.json']
        keys(report,('schemaVersion','kind','modes','runtimeLimitations'))
        require(report['schemaVersion']=='1.0.0' and report['kind']=='resolved_renderer_contract_not_pixel_capture','invalid renderer report')
        require(set(report['modes'])=={'light','dark'},'missing renderer mode')
        for mode,rendered in report['modes'].items():
            require(set(rendered)==set(elements),'renderer element coverage mismatch')
            for eid,item in rendered.items():
                e=elements[eid]; require(item['screen']==e['screen'] and item['component']==e['component'],'renderer identity mismatch')
                props=comps[e['component']]['properties']
                require(set(item['properties'])==set(props),'renderer property coverage mismatch')
                for prop,r in item['properties'].items():
                    b=props[prop]['binding']; origin='component:'+e['component']
                    v=variants.get(e.get('variant'),{})
                    if prop in v.get('properties',{}): b=v['properties'][prop];origin='variant:'+e['variant']
                    for exact in (False,True):
                        for o in overrides:
                            if o['scope']=='screen' and o['target']==e['screen'] and o.get('component')==e['component'] and o['property']==prop and ((exact and o.get('variant') is not None and o.get('variant')==e.get('variant')) or (not exact and o.get('variant') is None)):
                                b=o['binding'];origin='screen:'+e['screen']
                    for o in overrides:
                        if o['scope']=='element' and o['target']==eid and o['property']==prop:b=o['binding'];origin='element:'+eid
                    chain=[]
                    while 'ref' in b:
                        t=b['ref'];chain.append(t);b=ts[t].get('modes',{}).get(mode,ts[t]['default'])
                    require(r['configured']==b['value'] and r['origin']==origin and r['tokens']==chain,'renderer resolution mismatch: '+eid+'.'+prop)
                    require(type(r['applied']) is bool and (('effective' in r)==r['applied']),'invalid applied marker')
                    if prop in ('glass_opacity','glass_blur','glass_edge') or (e['component']=='navigation' and prop in ('spacing','text_color')):
                        require(not r['applied'],'unsupported property reported as active')
                    if r['applied'] and prop=='animation_ms':
                        require(r['effective']==(r['configured'] if r['configured']>=50 else 0),'invalid effective duration')
                    if r['applied'] and prop=='icon' and r['configured']=='hidden':
                        require(r['effective'] is None,'hidden icon reported visible')
                    if r['applied'] and prop not in ('icon','animation_ms'):
                        require(r['effective']==r['configured'],'effective value mismatch')
    if 'semantic-changes.json' in d:
        stable=d['semantic-changes.json'];require(isinstance(stable,list) and len(stable)==len(history),'semantic history count mismatch')
        for tx,raw in zip(stable,history):
            keys(tx,('id','at','changes'));require(tx['id']==raw['id'] and tx['at']==raw['at'],'semantic transaction identity mismatch')
            require(isinstance(tx['changes'],list),'invalid semantic changes')
            for c in tx['changes']:
                keys(c,('file','path','op','before','after'))
                if c['file']=='overrides.json':
                    require(c['path'].startswith('/by-id/'),'unstable semantic override path')
                    for value in (c['before'],c['after']):
                        if value is not None:
                            k='|'.join([value['scope'],value['target'],value.get('component','-'),value.get('variant','-'),value['property']])
                            require(c['path']=='/by-id/'+k,'semantic override identity mismatch')
    if 'diagnostics.json' in d:
        diag=d['diagnostics.json']
        require(diag['schemaVersion']=='1.0.0' and diag['savedOnly'] is True and isinstance(diag['events'],list) and len(diag['events'])<=100,'invalid diagnostics')
        for event in diag['events']:
            keys(event,('event','element','property','mode','at'))
            require(event['event'] in ('invalid_edit','discarded_draft') and event['element'] in elements and event['mode'] in ('light','dark'),'invalid diagnostic event')
    return len(ts),len(elements)

if __name__=='__main__':
    if len(sys.argv)!=2: print('Usage: validate.py <folder-or-zip>',file=sys.stderr); sys.exit(2)
    try:
        n,e=validate(load(sys.argv[1])); print(f'OK: {n} tokens, {e} elements; structure/dependencies and optional renderer resolution validated; no pixel capture.')
    except (ValueError,TypeError,KeyError,OSError,zipfile.BadZipFile,OverflowError,RecursionError) as ex:
        print(f'INVALID: {ex}',file=sys.stderr); sys.exit(1)
