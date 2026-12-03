public without sharing class StressConfig {
    public static String populatorMode = 'COUNT';
    public static String validatorMode = 'RECORD_DIFF';
    public static String writerMode = 'UPDATE_PARENT';
    public static Integer maxLevel = 3;
    public static Integer fanOut = 1;
    public static Integer throwAtLevel = -1;
    public static Integer continueOnErrorLevel = -1;
    public static Map<String, Object> knobs = new Map<String, Object>();

    public static Object knob(String name, Object defaultValue) {
        return knobs.containsKey(name) ? knobs.get(name) : defaultValue;
    }
}
