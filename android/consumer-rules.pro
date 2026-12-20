# Keep all Pigeon-generated platform channel classes.
# R8 minification in release builds would otherwise rename or strip these,
# breaking the Dart<->Kotlin codec at runtime.
-keep class com.creativeadvtech.scanmynet_sdk.** { *; }

# The Android host code. The report and response models are read and written by Gson through
# reflection, so their field names must survive R8.
-keepattributes Signature
-keepattributes *Annotation*
-keep class com.creative.tools.rest.dto.** { <fields>; }
-keepclassmembers,allowobfuscation class * {
  @com.google.gson.annotations.SerializedName <fields>;
}
