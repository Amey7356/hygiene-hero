import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Advanced AI-powered waste classifier using Google Gemini 1.5 Flash.
class GeminiWasteClassifier {
  const GeminiWasteClassifier();

  static const String _apiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: 'AIzaSyDonMQNq2uL0ZWIez390pw1w0mS0wMMbYA',
  );
  static const String _model = 'gemini-1.5-flash';

  String get _endpoint =>
      'https://generativelanguage.googleapis.com/v1/models/$_model:generateContent?key=$_apiKey';

  static const List<String> _validCategories = [
    'Organic',
    'Plastic',
    'Paper',
    'E-waste',
    'Medical',
    'Chemical',
    'Metal',
    'Glass',
    'Hazardous',
    'Construction',
    'Drain Blockage',
    'Dead Animal',
    'Other',
  ];

  Future<WasteClassificationResult?> classifyDetailed(String imagePath) async {
    if (_apiKey == 'YOUR_GEMINI_API_KEY_HERE' || _apiKey.isEmpty) {
      return _fallbackResult(
        'API Key not configured. Please add your key in gemini_waste_classifier.dart.',
      );
    }

    try {
      final imageBytes = await File(imagePath).readAsBytes();
      final base64Image = base64Encode(imageBytes);
      final mimeType = _getMimeType(imagePath);

      final requestBody = {
        'contents': [
          {
            'parts': [
              {
                'inline_data': {'mime_type': mimeType, 'data': base64Image},
              },
              {
                'text': '''You are a Professional Municipal Waste Expert AI. 
Analyze this image with 99.9% precision. 
Identify the primary visible garbage type and respond ONLY with a valid JSON:
{
  "category": "<one of: Organic, Plastic, Paper, E-waste, Medical, Chemical, Metal, Glass, Hazardous, Construction, Drain Blockage, Dead Animal, Other>",
  "description": "<detailed 1-sentence analysis of the visible waste>",
  "severity": "<Low, Medium, High>",
  "confidence": <0.0 to 1.0>,
  "reasoning": "<why did you choose this category? mention specific visible features>"
}

Rules:
- Organic means food scraps, leaves, garden waste, fruit/vegetable peels, or other biodegradable wet waste.
- Chemical means visible chemical containers, paint, oil, pesticide, solvent, battery leakage, acid/alkali, or unknown liquid spill.
- Hazardous means dangerous non-medical risk such as sharp mixed debris, toxic labels, broken tube lights, contaminated material, or unsafe mixed waste.
- Medical means syringes, bandages, medicine strips, PPE, blood-stained material, or hospital waste.
- E-waste means electronics, wires, chargers, circuit boards, batteries, bulbs, or appliances.
- Construction means bricks, cement, rubble, tiles, wood, plaster, or demolition debris.
- Drain Blockage means garbage blocking a gutter, sewer, drain, or water channel.
- Dead Animal means a visible carcass.
- If multiple types are visible, choose the type with the highest public-health risk in this order: Medical, Chemical, Hazardous, Dead Animal, Drain Blockage, E-waste, Glass, Construction, Organic, Plastic, Paper, Metal, Other.
- Do not classify every plastic bag as Plastic if it mainly contains food/organic waste, medical waste, chemical waste, or hazardous waste.
- Be extremely strict. No conversational text, only the JSON object.''',
              },
            ],
          },
        ],
        'generationConfig': {'temperature': 0.05, 'maxOutputTokens': 300},
      };

      final response = await http
          .post(
            Uri.parse(_endpoint),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(requestBody),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final candidates = data['candidates'] as List<dynamic>?;
        final content = candidates?.isNotEmpty == true
            ? candidates!.first['content'] as Map<String, dynamic>?
            : null;
        final parts = content?['parts'] as List<dynamic>?;
        final text = parts?.isNotEmpty == true
            ? parts!.first['text'] as String?
            : null;
        if (text != null) return _parseResult(text);
      } else {
        return _fallbackResult(
          'AI Service Error: ${response.statusCode}. Check if your API key is restricted or quota exceeded.',
        );
      }
    } catch (e) {
      debugPrint('AI Error: $e');
      return _fallbackResult('Connection Error: $e');
    }
    return _fallbackResult('Unknown error occurred during AI analysis.');
  }

  Future<String?> classify(String imagePath) async {
    final result = await classifyDetailed(imagePath);
    return result?.category;
  }

  WasteClassificationResult? _parseResult(String text) {
    try {
      final cleaned = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();
      final jsonText =
          RegExp(r'\{[\s\S]*\}').firstMatch(cleaned)?.group(0) ?? cleaned;
      final json = jsonDecode(jsonText) as Map<String, dynamic>;
      final rawCat = json['category'] as String? ?? 'Other';
      return WasteClassificationResult(
        category: _validCategories.contains(rawCat) ? rawCat : 'Other',
        description: json['description'] as String? ?? 'Waste detected.',
        severity: json['severity'] as String? ?? 'Medium',
        confidence: (json['confidence'] as num?)?.toDouble() ?? 0.9,
        reasoning: json['reasoning'] as String? ?? 'Based on visual features.',
      );
    } catch (_) {
      return _fallbackResult('Failed to parse AI response.');
    }
  }

  WasteClassificationResult _fallbackResult(String reasoning) {
    return WasteClassificationResult(
      category: 'Other',
      description: 'AI Analysis Unavailable.',
      severity: 'Low',
      confidence: 0.0,
      reasoning: reasoning,
    );
  }

  String _getMimeType(String path) {
    if (path.endsWith('.png')) return 'image/png';
    if (path.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}

class WasteClassificationResult {
  final String category;
  final String description;
  final String severity;
  final double confidence;
  final String reasoning;

  const WasteClassificationResult({
    required this.category,
    required this.description,
    required this.severity,
    required this.confidence,
    required this.reasoning,
  });
}
