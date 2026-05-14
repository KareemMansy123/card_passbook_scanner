import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Thin wrapper around ML Kit text recognition.
/// The wrapper exists so the rest of the app depends on an interface rather
/// than the third-party SDK directly — easier to mock in tests, easier to
/// swap engines later.
abstract class OcrService {
  Future<String> extractText(File image);
  Future<void> dispose();
}

class MlKitOcrService implements OcrService {
  MlKitOcrService([TextRecognizer? recognizer])
      : _recognizer =
            recognizer ?? TextRecognizer(script: TextRecognitionScript.latin);

  final TextRecognizer _recognizer;

  @override
  Future<String> extractText(File image) async {
    final InputImage input = InputImage.fromFile(image);
    final RecognizedText result = await _recognizer.processImage(input);
    return result.text;
  }

  @override
  Future<void> dispose() => _recognizer.close();
}
