import json, sys, re
path = sys.argv[1]
raw = open(path).read()
start = raw.find('{')
data = json.loads(raw[start:])
res = data.get('result') or data.get('data') or {}
logs = res.get('logs') or ''
logs = logs.replace('&#124;', '|')
ok = res.get('success')
compiled = res.get('compiled')
print('compiled=%s success=%s' % (compiled, ok))
if res.get('compileProblem'):
    print('COMPILE PROBLEM:', res.get('compileProblem'), 'line', res.get('line'), 'col', res.get('column'))
if res.get('exceptionMessage'):
    print('EXCEPTION:', res.get('exceptionMessage')[:3000])
    print('STACK:', (res.get('exceptionStackTrace') or '')[:1500])
found = False
for line in logs.split('\n'):
    i = line.find('STRESS_RESULT ')
    if i >= 0:
        found = True
        payload = line[i + len('STRESS_RESULT '):]
        try:
            print(json.dumps(json.loads(payload), indent=1)[:20000])
        except Exception:
            print(payload[:20000])
    elif 'STRESS_NOTE' in line:
        print(line[line.find('STRESS_NOTE'):][:2000])
if not found:
    tail = [l for l in logs.split('\n') if 'FATAL_ERROR' in l or 'EXCEPTION_THROWN' in l or 'LIMIT_USAGE' in l][:20]
    print('NO STRESS_RESULT. log size=%d' % len(logs))
    for l in tail:
        print('  ', l[:400])
