import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Reads the text on a receipt photo. An interface so AddExpenseCubit can be
/// tested without a phone camera or ML Kit.
abstract interface class ReceiptTextReader {
  Future<String> read(String imagePath);
}

/// Runs Google ML Kit text recognition on the phone. The photo itself never
/// leaves the device; only the text goes to the server.
class MlKitReceiptTextReader implements ReceiptTextReader {
  @override
  Future<String> read(String imagePath) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final result = await recognizer.processImage(
        InputImage.fromFilePath(imagePath),
      );
      return result.text;
    } finally {
      await recognizer.close();
    }
  }
}
