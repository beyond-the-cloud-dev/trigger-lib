List<String> ballast = new List<String>();
String chunk = 'x'.repeat(1000000);
for (Integer i = 0; i < 40; i++) {
    ballast.add(chunk + i);
    StressProbe.note('allocated MB=' + (i + 1) + ' heap=' + Limits.getHeapSize() + ' limit=' + Limits.getLimitHeapSize());
}
StressProbe.note('done heap=' + Limits.getHeapSize());
