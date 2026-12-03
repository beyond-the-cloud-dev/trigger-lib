Integer x = 0;
Integer t0 = Limits.getCpuTime();
while (Limits.getCpuTime() < 30000) {
    for (Integer i = 0; i < 10000; i++) { x += i; }
    if (Math.mod(Limits.getCpuTime(), 1000) < 3) {
        System.debug(LoggingLevel.ERROR, 'STRESS_NOTE cpu=' + Limits.getCpuTime());
    }
}
System.debug(LoggingLevel.ERROR, 'STRESS_NOTE end cpu=' + Limits.getCpuTime());
