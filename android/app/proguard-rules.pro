# Install attribution (Singular, D15): keep the SDK and the Play Install Referrer client intact under R8.
-keep class com.singular.sdk.** { *; }
-keep public class com.android.installreferrer.** { *; }
