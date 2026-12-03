import json, sys
path = sys.argv[1]
drop = set(sys.argv[2].split(',')) if len(sys.argv) > 2 else set()
raw = open(path).read()
data = json.loads(raw[raw.find('{'):])
res = data.get('result') or {}
logs = (res.get('logs') or '').replace('&#124;', '|')
print('success=%s' % res.get('success'))
if res.get('compileProblem'):
    print('COMPILE PROBLEM:', res.get('compileProblem'), 'line', res.get('line'))
if res.get('exceptionMessage'):
    print('EXCEPTION:', res.get('exceptionMessage')[:1500])
notes = []
for line in logs.split('\n'):
    i = line.find('STRESS_RESULT ')
    if i >= 0:
        payload = json.loads(line[i + len('STRESS_RESULT '):])
        for k in list(payload.keys()):
            if k in drop:
                payload.pop(k)
        lg = payload.get('logger', {})
        if 'firstEntries' in lg and 'entries' in drop:
            lg.pop('firstEntries')
        print(json.dumps(payload, sort_keys=True))
    elif 'STRESS_NOTE' in line:
        notes.append(line[line.find('STRESS_NOTE') + 12:])
if notes:
    print('NOTES (%d):' % len(notes))
    for n in notes[: int(sys.argv[3]) if len(sys.argv) > 3 else 400]:
        print('  ' + n[:600])
