# KiraKanit R8 / ProGuard keep rules

# Kotlinx Serialization
-keepattributes *Annotation*, InnerClasses
-dontnote kotlinx.serialization.AnnotationsKt
-keepclassmembers class kotlinx.serialization.json.** {
    *** Companion;
}
-keepclasseswithmembers class kotlinx.serialization.json.** {
    kotlinx.serialization.KSerializer serializer(...);
}
-keep,includedescriptorclasses class dev.kutluhangil.kirakanit.data.**$$serializer { *; }
-keepclassmembers class dev.kutluhangil.kirakanit.data.** {
    *** Companion;
}
-keepclasseswithmembers class dev.kutluhangil.kirakanit.data.** {
    kotlinx.serialization.KSerializer serializer(...);
}

# WorkManager workers instantiated via reflection
-keep class dev.kutluhangil.kirakanit.data.MediaUploadWorker {
    public <init>(android.content.Context, androidx.work.WorkerParameters);
}

# Google Play Billing & ML Kit
-keep class com.android.billingclient.api.** { *; }
-dontwarn com.google.mlkit.**
