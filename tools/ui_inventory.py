"""Source-site inventory, not proof of runtime behavior. Run from repository root."""
import csv, json, re
from collections import Counter
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'docs/ui-audit'

def mask(s):
    return re.sub(r"//[^\n]*|/\*[\s\S]*?\*/|\"(?:\\.|[^\"\\])*\"|'(?:\\.|[^'\\])*'|`(?:\\.|[^`\\])*`", lambda m: re.sub(r'[^\n]', ' ', m[0]), s)

def close(m, start, left='(', right=')'):
    depth=0
    for i in range(start,len(m)):
        if m[i]==left: depth+=1
        elif m[i]==right:
            depth-=1
            if depth==0: return i+1
    return len(m)

def short(s): return re.sub(r'\s+', ' ', s).strip()[:350]
def prop(s, key):
    m=mask(s)
    match=re.search(r'\b'+key+r'\s*:',m)
    if not match: return ''
    start=match.end(); depth=0
    for i in range(start,len(m)):
        if m[i] in '([{': depth+=1
        elif m[i] in ')]}': depth-=1
        if (m[i]==',' and depth==0) or depth<0: return short(s[start:i])
    return short(s[start:])

rows=[]
inputs=set('TextField TextFormField AppTextField DropdownButton DropdownButtonFormField Checkbox CheckboxListTile Radio RadioListTile RadioGroup Switch SwitchListTile Slider RangeSlider CupertinoTextField SearchBar'.split())
clicks=set('ElevatedButton FilledButton OutlinedButton TextButton IconButton FloatingActionButton GestureDetector InkWell PopupMenuButton ListTile BottomNavigationBar NavigationBar RefreshIndicator AppButton BackButton CloseButton ChoiceChip FilterChip ActionChip InputChip SegmentedButton showDialog showModalBottomSheet pickImage pickMultiImage pickFiles'.split())
for p in sorted((ROOT/'mobile/lib').rglob('*.dart')):
    s=p.read_text(encoding='utf-8'); m=mask(s)
    helpers=set(re.findall(r'Widget\s+(_\w+)\(',m))
    wrappers=set()
    for f in re.finditer(r'class\s+(\w+)\s+extends\s+(?:StatelessWidget|StatefulWidget)',m):
        end=m.find('\nclass ',f.end()); body=s[f.end():end if end!=-1 else len(s)]
        if re.search(r'final\s+(?:VoidCallback|ValueChanged|Function)|final.*onTap|final.*onPressed',body): wrappers.add(f[1])
    candidates=inputs|clicks|helpers|wrappers|{'_ActionCard','_RoleCard','_Input','_SocialButton','TonalCard'}
    for c in re.finditer(r'\b(\w+)(?:<[^\n;()]+>)?(?:\.(?:icon|adaptive|extended))?\s*\(',m):
        typ=c[1]
        if typ not in candidates: continue
        end=close(m,c.end()-1); body=s[c.end():end-1]
        if body.lstrip().startswith('{') or re.match(r'\s*(?:BuildContext|String|bool|int|Map|double|TextEditingController)\b',body): continue
        handlers=[prop(body,k) for k in ['onPressed','onTap','onChanged','onSelected','onDestinationSelected','onRefresh','onSubmitted','onLongPress']]
        if typ=='ListTile' and not any(handlers): continue
        if typ in wrappers|{'TonalCard'} and not any(handlers): continue
        category='input' if typ in inputs or (typ in helpers and ('Controller' in body or 'controller' in body)) or typ=='_Input' else 'clickable'
        label=''
        for key in ['label','labelText','hintText','tooltip','title','controller']:
            value=prop(body,key)
            if value: label=value;break
        if not label:
            text=re.search(r"(?:Text|Icon)\(\s*([^\n,)]+)",body)
            label=text[1] if text else short(body[:90]) or typ
        validation='; '.join(f'{k}={prop(body,k)}' for k in ['validator','keyboardType','obscureText','maxLength','maxLines','enabled','readOnly','isLoading'] if prop(body,k))
        services=re.findall(r"import ['\"]([^'\"]*Network/[^'\"]+)",s)
        endpoints=[]
        for service in services:
            file=(p.parent/service).resolve()
            if file.exists(): endpoints.extend(re.findall(r"['\"]((?:accounts|farms|marketplace|orders|payments|inventory|community|feedback|notifications|weather|market-prices)[^'\"]*)['\"]",file.read_text(encoding='utf-8')))
        handler='; '.join(filter(None,handlers)) or ('implicit navigation / dialog / helper; inspect source' if category=='clickable' else 'controller / enclosing form')
        rows.append(dict(platform='Flutter',file=p.relative_to(ROOT).as_posix(),line=s.count('\n',0,c.start())+1,screen=p.stem,control_name=label,control_type=typ,category=category,current_handler=handler,expected_action=f'{label}: change value / validate on submit' if category=='input' else f'{label}: execute associated action and update visible state',validation_rules=validation or 'No inline rules; enclosing handler requires review',api_endpoint='; '.join(sorted(set(endpoints))) or 'None identified locally',status='NOT TESTED',evidence='Source inventory only; handler presence is not verification'))
for p in sorted((ROOT/'admin-web/src').rglob('*.jsx')):
    if '.test.' in p.name: continue
    s=p.read_text(encoding='utf-8')
    for match in re.finditer(r'<([A-Za-z][\w.]*)\b',s):
        typ=match[1]; i=match.end(); depth=0; quote=None
        while i<len(s):
            char=s[i]
            if quote:
                if char=='\\': i+=2;continue
                if char==quote: quote=None
            elif char in "'\"`": quote=char
            elif char=='{': depth+=1
            elif char=='}': depth-=1
            elif char=='>' and depth==0: break
            i+=1
        tag=s[match.end():i]
        if typ not in {'input','textarea','select','button','a','form','DataTable','ConfirmDialog','DetailDrawer'} and not re.search(r'\bon(?:Click|Change|Submit)\s*=',tag): continue
        category='input' if typ in {'input','textarea','select'} else 'clickable'
        attrs=[]
        for key in ['onClick','onChange','onSubmit','onConfirm','onClose','onRowClick','onRefresh','href']:
            found=re.search(r'\b'+key+r'\s*=\s*',tag)
            if found:
                start=found.end(); end=close(mask(tag),start,'{','}') if tag[start:start+1]=='{' else tag.find(' ',start)
                attrs.append(key+'='+short(tag[start:end if end>start else len(tag)]))
        label=re.search(r'(?:aria-label|placeholder|title|name)\s*=\s*[\"\']([^\"\']+)',tag)
        inner=s[i+1:s.find('</'+typ,i+1)] if '</'+typ in s[i+1:] else ''
        name=label[1] if label else short(re.sub(r'<[^>]*>|\{[^}]*\}', '',inner))[:100]
        if not name: name=short(re.search(r'\bvalue=([^\n]+)',tag)[1]) if re.search(r'\bvalue=([^\n]+)',tag) else typ
        validation=short('; '.join(re.findall(r'\b(?:required|disabled|readOnly|min|max|minLength|maxLength|pattern|type|step)(?:\s*=\s*(?:\{[^}]*\}|"[^"]*"))?',tag)))
        apis=sorted(set(re.findall(r'\b\w+Api\.\w+',s)))
        rows.append(dict(platform='React',file=p.relative_to(ROOT).as_posix(),line=s.count('\n',0,match.start())+1,screen=p.stem,control_name=name,control_type=typ,category=category,current_handler='; '.join(attrs) or 'native form submit / enclosing handler',expected_action=f'{name}: validate/update value' if category=='input' else f'{name}: execute action and update visible state',validation_rules=validation or 'No inline rules; enclosing handler requires review',api_endpoint='; '.join(apis) or 'None identified locally',status='NOT TESTED',evidence='Source inventory only; handler presence is not verification'))
# Evidence is maintained separately and matched narrowly; never auto-PASS based on handlers.
evidence_file=OUT/'evidence.json'
if evidence_file.exists():
    for rule in json.loads(evidence_file.read_text(encoding='utf-8')):
        for row in rows:
            if row['file']==rule['file'] and (not rule.get('type') or row['control_type']==rule['type']) and (not rule.get('name') or rule['name'] in row['control_name']):
                row['status']=rule['status']; row['evidence']=rule['evidence']
for n,r in enumerate(rows,1): r['id']=f'UI-{n:04}'
OUT.mkdir(exist_ok=True,parents=True)
with (OUT/'controls.csv').open('w',encoding='utf-8',newline='') as f:
    writer=csv.DictWriter(f,fieldnames=['id']+[k for k in rows[0] if k!='id']);writer.writeheader();writer.writerows(rows)
summary={p:dict(Counter(r['category'] for r in rows if r['platform']==p))|dict(Counter(r['status'] for r in rows if r['platform']==p)) for p in ['Flutter','React']}
(OUT/'counts.json').write_text(json.dumps(summary,indent=2),encoding='utf-8')
lines=['# Interactive control source inventory','','Counts are source sites, including reusable component definitions and call sites, not expanded runtime table rows. Modal/form/picker entry points are included as clickable controls. Status refers only to the evidence listed; mocked tests are not live E2E verification. API entries can be screen-level candidates; resolve in the service file when multiple are listed. Every unverified behavior stays NOT TESTED.','','| ID | File:line | Screen | Control | Type | Handler | Expected | Validation | API | Status | Evidence |','|---|---|---|---|---|---|---|---|---|---|---|']
for r in rows:
    values=[r['id'],f"{r['file']}:{r['line']}",r['screen'],r['control_name'],r['control_type'],r['current_handler'],r['expected_action'],r['validation_rules'],r['api_endpoint'],r['status'],r['evidence']]
    lines.append('| '+' | '.join(str(v).replace('|','\\|').replace('\n',' ') for v in values)+' |')
(OUT/'controls.md').write_text('\n'.join(lines)+'\n',encoding='utf-8')
print(json.dumps(summary))
