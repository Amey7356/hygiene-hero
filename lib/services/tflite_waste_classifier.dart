import 'dart:math';

/// TODO(ai): Replace this stub with a real TFLite-powered waste classifier.
/// Possible implementation:
///  - Add the tflite_flutter package
///  - Load a quantized MobileNet-style model trained on waste categories
///  - Normalize input image and run inference on-device
///  - Return the most confident label with a confidence score
class TfliteWasteClassifier {
  const TfliteWasteClassifier();

  static const _mockCategories = <String>[
    'Plastic',
    'Paper',
    'Wet Waste',
    'E-waste',
    'Medical',
    'Other',
  ];

  /// Classifies the waste image at [imagePath].
  ///
  /// Currently returns a pseudo-random suggestion to unblock the UI flow.
  /// The method is async to match the future real implementation signature.
  Future<String?> classify(String imagePath) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (imagePath.isEmpty) return null;

    final seed = imagePath.hashCode ^ DateTime.now().millisecondsSinceEpoch;
    final index = Random(seed).nextInt(_mockCategories.length);
    return _mockCategories[index];
  }
}







