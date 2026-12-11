# R8 rules for the release build.
#
# MediaPipe reads its task options as protobuf-lite messages, and protobuf-lite
# finds message fields by name through reflection. Without these rules R8
# renames the fields and the landmarker fails at start with "Field platform_
# for ... not found" (release builds only; debug builds are not shrunk).
-keep class com.google.mediapipe.** { *; }
-keep class com.google.protobuf.** { *; }
-keepclassmembers class * extends com.google.protobuf.GeneratedMessageLite {
    <fields>;
}
-dontwarn com.google.mediapipe.**
-dontwarn com.google.protobuf.**
