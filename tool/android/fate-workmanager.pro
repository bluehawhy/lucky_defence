# WorkManager 2.7.0 uses Room 2.2.5 to look up WorkDatabase_Impl by name
# and instantiate it reflectively before Flutter starts. AGP 9 strict R8
# does not keep an implicit constructor from Room's old consumer rule.
-keep class androidx.work.impl.WorkDatabase {
    <init>();
}
-keep class androidx.work.impl.WorkDatabase_Impl {
    <init>();
}
