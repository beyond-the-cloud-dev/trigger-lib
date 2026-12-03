List<String> hold = new List<String>();
String chunk = 'x'.repeat(4000);
for (Integer i = 0; i < 9000; i++) {
    hold.add(chunk + i);
    if (Math.mod(i, 1000) == 0) {
        System.debug(LoggingLevel.ERROR, 'STRESS_NOTE heap=' + Limits.getHeapSize() + ' limit=' + Limits.getLimitHeapSize() + ' cpu=' + Limits.getCpuTime() + ' cpuLimit=' + Limits.getLimitCpuTime());
    }
}
System.debug(LoggingLevel.ERROR, 'STRESS_NOTE end heap=' + Limits.getHeapSize());
