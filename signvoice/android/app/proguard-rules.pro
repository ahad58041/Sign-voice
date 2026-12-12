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

# MediaPipe logs through Flogger, which finds the calling code by walking the
# stack for its own class names; renamed, it fails with "no caller found on
# the stack" when the MediaPipe graph class loads.
-keep class com.google.common.flogger.** { *; }
-dontwarn com.google.common.flogger.**
