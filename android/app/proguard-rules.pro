# Room creates WorkDatabase_Impl by reflection. R8 was deleting its
# empty constructor, so process start crashed with:
# Failed to create an instance of androidx.work.impl.WorkDatabase
-keep class * extends androidx.room.RoomDatabase {
    public <init>();
}
-keep class androidx.work.impl.** {
    public <init>();
}

# Scheduled reminders are delivered by a broadcast receiver that Gson-parses
# the alarm payload. R8 strips the anonymous TypeToken signature unless these
# are kept, so the alarm fires and the notification is never shown.
-keepattributes Signature
-keepattributes *Annotation*
-keepattributes InnerClasses
-keepattributes EnclosingMethod

-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken

-keepclassmembers,allowobfuscation class * {
    @com.google.gson.annotations.SerializedName <fields>;
}

-keep class com.dexterous.flutterlocalnotifications.models.** { *; }
-keep class com.dexterous.flutterlocalnotifications.models.styles.** { *; }
