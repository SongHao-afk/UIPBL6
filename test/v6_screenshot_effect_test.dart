import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_pbl6/src/module/phishing/data/model/prediction_response_dto.dart';
import 'package:flutter_pbl6/src/module/phishing/domain/entity/prediction_result.dart';
import 'package:flutter_pbl6/src/module/phishing/presentation/widgets/scan_features_card.dart';
import 'fixtures.dart';

Map<String, dynamic> v6Json({double cap = 0}) => {
  ...predictionJson(),
  'prediction': 'PHISHING',
  'phishing_probability': .93,
  'threshold': .11,
  'mode': 'full',
  'features_used': {'url': true, 'html': true, 'screenshot': true},
  'html_status': 'HTML_VALID',
  'screenshot_status': 'IMAGE_VALID',
  'text_probability': .93,
  'text_threshold': .11,
  'screenshot_effect': {
    'adjustment_logit': 0.0,
    'cap_logit': cap,
    'changed_label': false,
    'image_only_probability': .4,
    'image_only_threshold': .23,
  },
};

Future<void> pumpCards(WidgetTester tester, PredictionResult result) =>
    tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                ScanFeaturesCard(result: result),
                AnalysisDetailsCard(result: result, type: ScanType.full),
              ],
            ),
          ),
        ),
      ),
    );

void main() {
  test('v6 fields parse and survive the history round-trip', () {
    final result = PredictionResponseDto.fromJson(v6Json(cap: 2.5)).toEntity();
    expect(result.textProbability, .93);
    expect(result.screenshotEffect!.capLogit, 2.5);
    expect(result.screenshotEffect!.imageOnlyThreshold, .23);
    final again = PredictionResponseDto.fromJson(
      PredictionResponseDto(result).toJson(),
    ).toEntity();
    expect(again.screenshotEffect!.imageOnlyProbability, .4);
    expect(again.textThreshold, .11);
  });

  test('v5 responses and old history entries have no v6 fields', () {
    final result = PredictionResponseDto.fromJson(predictionJson()).toEntity();
    expect(result.textProbability, isNull);
    expect(result.screenshotEffect, isNull);
    expect(
      PredictionResponseDto(result).toJson().containsKey('screenshot_effect'),
      isFalse,
    );
  });

  testWidgets('cap 0 is shown as a screenshot without effect', (tester) async {
    await pumpCards(
      tester,
      PredictionResponseDto.fromJson(v6Json()).toEntity(),
    );
    expect(find.text('Đã chụp, không tính vào điểm'), findsOneWidget);
    expect(find.text('Chỉ tính địa chỉ + nội dung'), findsOneWidget);
    expect(find.textContaining('không đổi được kết luận'), findsOneWidget);
    expect(find.textContaining('40,00% (để tham khảo'), findsOneWidget);
  });

  testWidgets('non-zero cap shows the bounded adjustment', (tester) async {
    await pumpCards(
      tester,
      PredictionResponseDto.fromJson(v6Json(cap: 2.5)).toEntity(),
    );
    expect(find.text('Đã chụp, không tính vào điểm'), findsNothing);
    expect(find.textContaining('giới hạn ±2,5'), findsOneWidget);
  });
}
