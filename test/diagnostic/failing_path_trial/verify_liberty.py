"""Check signal pin logic and supply pin identity for observed Nangate45 cell replacements."""
import argparse
import hashlib
import re
from pathlib import Path

def groups(text, kind):
    pattern = re.compile(r'(?m)^\s*' + kind + r'\s*\(\s*"?([\w]+)"?\s*\)\s*\{')
    tokens = re.compile(r'"(?:[^"\\]|\\.)*"|[{}]')
    for match in pattern.finditer(text):
        depth = 1
        for token in tokens.finditer(text, match.end()):
            if token[0] == "{":
                depth += 1
            elif token[0] == "}":
                depth -= 1
                if depth == 0:
                    yield match[1], text[match.end():token.start()]
                    break
        else:
            raise ValueError(f"Unterminated {kind} {match[1]}")

def attr(text, key):
    values = re.findall(r'(?m)^\s*'+key+r'\s*:\s*([^;]+);', text)
    if len(values) > 1:
        raise ValueError(f"Repeated {key}")
    return values[0].strip().strip('"').strip() if values else None

def signature(text):
    if re.search(r'\b(ff|ff_bank|latch|latch_bank|statetable|bus|bundle)\s*\(',text):
        raise ValueError("Only simple combinational gates supported")
    pins = {}
    for name, block in groups(text, 'pin'):
        direction=attr(block, 'direction')
        fn=attr(block, 'function')
        if direction not in ('input','output') or (direction=='output' and not fn):
            raise ValueError(f"Unsupported or missing logic on {name}")
        pins[name]=(direction,fn,attr(block,'three_state'))
    if not any(v[0]=='output' for v in pins.values()):
        raise ValueError("No outputs")
    power = {k:(attr(v,'pg_type'),attr(v,'voltage_name')) for k,v in groups(text, 'pg_pin')}
    return pins,power

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('liberty',type=Path)
    p.add_argument('changes',type=Path,nargs='+',help='changes.log listing REPLACED lines')
    args=p.parse_args()
    print('liberty sha256',hashlib.sha256(args.liberty.read_bytes()).hexdigest())
    text=re.sub(r'/\*.*?\*/','',args.liberty.read_text(),flags=re.S)
    definitions=dict(groups(text,'cell'))
    pairs=set()
    for log in args.changes:
        observed=re.findall(r'^REPLACED\s+(\S+)\s+(\w+)\s+(\w+)\s+',log.read_text(),re.M)
        count=int(re.search(r'^CELL_CHANGES (\d+)',log.read_text(),re.M)[1])
        if count!=len(observed) or count!=len({n for n,_,_ in observed}):
            raise ValueError(f'{log}: inconsistent replacement count')
        print(log.parent.name,count)
        pairs.update((a,b) for _,a,b in observed)
    for a,b in sorted(pairs):
        left=signature(definitions[a]); right=signature(definitions[b])
        if left!=right:
            raise ValueError(f'Functional mismatch: {a} {b}')
        pins,power=left
        print(a,b,len(pins), {k:v[1] for k,v in pins.items() if v[0]=='output'},sorted(power))
    print('Verified pairs',len(pairs))
if __name__=='__main__':
    main()
