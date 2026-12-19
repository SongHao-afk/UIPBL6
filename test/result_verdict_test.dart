import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_pbl6/src/common/theme/app_theme.dart';
import 'package:flutter_pbl6/src/common/utils/percent.dart';
import 'package:flutter_pbl6/src/common/widgets/surface_card.dart';
import 'package:flutter_pbl6/src/core/network/api_exception.dart';
import 'package:flutter_pbl6/src/module/phishing/data/model/health_response_dto.dart';
import 'package:flutter_pbl6/src/module/phishing/data/model/prediction_response_dto.dart';
import 'package:flutter_pbl6/src/module/phishing/data/model/scan_explanation_dto.dart';
import 'package:flutter_pbl6/src/module/phishing/domain/entity/prediction_result.dart';
import 'package:flutter_pbl6/src/module/phishing/presentation/pages/scan_result_page.dart';
import 'package:flutter_pbl6/src/module/phishing/presentation/utils/result_verdict.dart';
import 'fixtures.dart';

PredictionResult scan(
  String label,
  double probability, {
  bool page = true,
  Map<String, dynamic> extra = const {},
}) => PredictionResponseDto.fromJson({
  ...predictionJson(),
  'prediction': label,
  'phishing_probability': probability,
  'threshold': .31,
  'mode': page ? 'full' : 'url',
  'features_used': {'url': true, 'html': page, 'screenshot': page},
  'html_status': page ? 'CAPTURED' : 'HTTP_403_BLOCKED',
  'screenshot_status': page ? 'CAPTURED' : 'HTTP_403_BLOCKED',
  ...extra,
}).toEntity();

void main() {
  test('verdict has the headline and level of the backend explanation', () {
    // (label, score, page read?) -> app/explanation.py build_explanation
    for (final (result, tone, headline) in [
      (
        scan('PHISHING', .9925),
        RiskTone.danger,
        'Nhiều khả năng là trang lừa đảo',
      ),
      (
        scan('PHISHING', .8),
        RiskTone.danger,
        'Nhiều khả năng là trang lừa đảo',
      ),
      (scan('PHISHING', .36), RiskTone.caution, 'Trang này đáng nghi'),
      (scan('BENIGN', .0034), RiskTone.safe, 'Chưa thấy dấu hiệu lừa đảo'),
      (
        scan('BENIGN', .16),
        RiskTone.safe,
        'Chưa đủ dấu hiệu lừa đảo, nhưng nên cẩn thận',
      ),
      (
        scan('BENIGN', .05, page: false),
        RiskTone.caution,
        'Chưa đủ thông tin để kết luận',
      ),
    ]) {
      final verdict = ResultVerdict.of(result);
      expect(verdict.tone, tone, reason: headline);
      expect(verdict.headline, headline);
    }
  });

  test('percentages are rounded like the backend text', () {
    expect(formatPercent(.00339355), '0,34%');
    expect(formatPercent(.36036518), '36%');
    expect(formatPercent(.99252937), '99,25%');
    expect(formatPercent(.000001), 'dưới 0,01%');
    expect(formatPercent(.999999), 'trên 99,99%');
  });

  test('a refused URL says why', () {
    String message(Object? data) => ApiException.map(
      DioException(
        requestOptions: RequestOptions(),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(),
          statusCode: 422,
          data: data,
        ),
      ),
    ).message;
    expect(
      message({
        'detail': 'Hostname could not be resolved to a public IP address',
      }),
      contains('Không tìm thấy trang này'),
    );
    expect(
      message({'detail': 'Local and internal hostnames cannot be crawled'}),
      contains('mạng nội bộ'),
    );
    // FastAPI's own validation errors are a list.
    expect(
      message({
        'detail': [
          {'msg': 'x'},
        ],
      }),
      contains('không nhận địa chỉ này'),
    );
  });

  test('health tells whether explanations have sources', () {
    Map<String, dynamic> health([Object? enabled]) => {
      'status': 'ok',
      'model_loaded': true,
      'browser_enabled': true,
      'explanation_enabled': ?enabled,
    };
    expect(
      HealthResponseDto.fromJson(health(true)).toEntity().explanationEnabled,
      isTrue,
    );
    expect(
      HealthResponseDto.fromJson(health()).toEntity().explanationEnabled,
      isNull,
    );
  });

  for (final width in [320.0, 390.0, 1280.0]) {
    testWidgets('result page at $width: one headline, then why', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 5000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const path = '/api/v1/scans/0123456789abcdef0123456789abcdef/explanation';
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: ScanResultPage(
            result: scan(
              'PHISHING',
              .36036518,
              extra: {
                'explanation_url': path,
                'text_probability': .24394575,
                'text_threshold': .31,
                'screenshot_effect': {
                  'adjustment_logit': .557388,
                  'cap_logit': 3.0,
                  'changed_label': true,
                  'image_only_probability': .98416372,
                  'image_only_threshold': .58,
                },
              },
            ),
            type: ScanType.full,
            explanationLoader: (_) async => ScanExplanationDto.fromJson({
              'status': 'completed',
              'explanation': {
                'label': 'PHISHING',
                'level': 'medium',
                'headline': 'Trang này đáng nghi',
                'summary': 'Mức nghi ngờ: trung bình.',
                'reasons': [
                  {'title': 'Yêu cầu mật khẩu', 'influence': 'medium'},
                ],
              },
            }),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Trang này đáng nghi'), findsOneWidget);
      expect(find.text('PHISHING'), findsOneWidget);
      expect(find.text('Ảnh hưởng vừa tới kết quả'), findsOneWidget);
      expect(find.textContaining('không tính ảnh thì 24%'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Giải thích kết quả')).dy,
        lessThan(tester.getTopLeft(find.text('Dữ liệu đã phân tích')).dy),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Thông số quét'));
      await tester.pumpAndSettle();
      expect(find.text('36,04%'), findsOneWidget);
      expect(find.textContaining('+0,56 logit'), findsOneWidget);
      expect(find.textContaining('làm đổi nhãn'), findsOneWidget);
      final cards = find.byType(SurfaceCard);
      expect(cards, findsNWidgets(2));
      expect(
        tester.getSize(cards.first).width,
        tester.getSize(cards.last).width,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
