# app.crashed sends the first line of our own code: keep our names and line numbers readable.
-keepnames class com.enesseval.kilitkelime.** { *; }
-keepattributes SourceFile, LineNumberTable

# kotlinx.serialization: keep generated serializers of our @Serializable classes.
-keepattributes *Annotation*, InnerClasses
-dontnote kotlinx.serialization.**
-keepclassmembers class com.enesseval.kilitkelime.** {
    *** Companion;
}
-keepclasseswithmembers class com.enesseval.kilitkelime.** {
    kotlinx.serialization.KSerializer serializer(...);
}
# Supabase / Ktor
-dontwarn org.slf4j.**
-dontwarn io.ktor.**

# Play In-App Review (review-ktx) refers to an annotation that is not packaged
-dontwarn com.google.android.gms.common.annotation.NoNullnessRewrite
