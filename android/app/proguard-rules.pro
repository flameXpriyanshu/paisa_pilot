# ML Kit text recognition ships optional recognizers for Chinese, Devanagari,
# Japanese and Korean scripts. We only bundle Latin, so tell R8 not to fail on
# the missing optional classes in release builds.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
