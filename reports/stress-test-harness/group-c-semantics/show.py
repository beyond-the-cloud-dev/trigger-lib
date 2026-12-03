import json, sys
path = sys.argv[1]
drop = set(sys.argv[2].split(',')) if len(sys.argv) > 2 and sys.argv[2] else {'limitsAtEmit', 'counters', 'runsByKey', 'maxHeapAtRunStart', 'runs'}
raw = open(path).read()
data = json.loads(raw[raw.find('{'):])
res = data.get('result') or data.get('data') or {}
print('compiled=%s success=%s' % (res.get('compiled'), res.get('success')))
if res.get('compileProblem'):
    print('COMPILE PROBLEM:', res.get('compileProblem'), 'line', res.get('line'))
if res.get('exceptionMessage'):
    print('EXCEPTION:', res.get('exceptionMessage')[:2000])
logs = (res.get('logs') or '').replace('&#124;', '|')
for line in logs.split('\n'):
    if 'STRESS_NOTE' in line:
        print(line[line.find('STRESS_NOTE'):][:3000])
    i = line.find('STRESS_RESULT ')
    if i >= 0:
        d = json.loads(line[i + 14:])
        lg = d.pop('logger', {})
        for k in drop:
            d.pop(k, None)
        print(json.dumps(d, indent=1)[:30000])
        print('LOGGER logCalls=%s flushCalls=%s docBufferPeak=%s maxIds=%s heapAtLastLog=%s countByKey=%s' % (lg.get('logCalls'), lg.get('flushCalls'), lg.get('docBufferPeak'), lg.get('maxRecordIdsPerError'), lg.get('heapAtLastLog'), json.dumps(lg.get('countByKey'))[:1500]))
        fe = lg.get('firstEntries') or []
        for e in fe[:6]:
            print('  ENTRY', e[:400])
