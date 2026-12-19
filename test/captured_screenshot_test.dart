import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_pbl6/src/module/phishing/data/model/prediction_response_dto.dart';
import 'package:flutter_pbl6/src/module/phishing/domain/entity/prediction_result.dart';
import 'package:flutter_pbl6/src/module/phishing/presentation/pages/scan_result_page.dart';
import 'package:flutter_pbl6/src/module/phishing/presentation/widgets/captured_screenshot_card.dart';
import 'fixtures.dart';

const scanId = '0123456789abcdef0123456789abcdef';
const shotPath = '/api/v1/scans/$scanId/screenshot';

// 1x1 PNG, enough for Image.memory to decode.
final pixel = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0xF8, 0xCF, 0xC0, 0xF0,
  0x1F, 0x00, 0x05, 0x00, 0x01, 0xFF, 0x89, 0x99, 0x3D, 0x1D, 0x00, 0x00,
  0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

PredictionResult fullResult({
  String? path = shotPath,
  bool screenshot = true,
  String status = 'CAPTURED',
}) => PredictionResponseDto.fromJson({
  ...predictionJson(),
  'mode': screenshot ? 'full' : 'url_html',
  'features_used': {'url': true, 'html': true, 'screenshot': screenshot},
  'html_status': 'CAPTURED',
  'screenshot_status': status,
  'screenshot_url': ?path,
}).toEntity();

Future<void> pumpPage(
  WidgetTester tester,
  PredictionResult result, {
  ScreenshotLoader? loader,
  ScanType type = ScanType.full,
}) async {
  // Tall surface so the lazily built ListView includes the screenshot card.
  tester.view.physicalSize = const Size(1000, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: ScanResultPage(
        result: result,
        type: type,
        screenshotLoader: loader,
      ),
    ),
  );
  await tester.pump();
}

void main() {
  test(
    'screenshot path is parsed, kept in history, and must be our API path',
    () {
      final result = fullResult();
      expect(result.screenshotUrl, shotPath);
      expect(
        PredictionResponseDto(result).toJson()['screenshot_url'],
        shotPath,
      );
      expect(
        fullResult(path: 'https://evil.example/shot.jpg').screenshotUrl,
        isNull,
      );
    },
  );

  testWidgets('full scan shows the captured screenshot from the server', (
    tester,
  ) async {
    final asked = <String>[];
    await pumpPage(
      tester,
      fullResult(),
      loader: (path) async {
        asked.add(path);
        return pixel;
      },
    );
    expect(find.text('Ảnh chụp trang'), findsNWidgets(2)); // card, inputs
    expect(asked, [shotPath]);
    expect(find.byType(Image), findsOneWidget);

    await tester.tap(find.byType(Image));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
  });

  testWidgets('expired screenshot shows a message instead of an image', (
    tester,
  ) async {
    await pumpPage(
      tester,
      fullResult(),
      loader: (_) async => throw StateError('404'),
    );
    await tester.pump();
    expect(find.byType(Image), findsNothing);
    expect(find.textContaining('khoảng 1 giờ'), findsOneWidget);
  });

  testWidgets('blocked site explains why there is no screenshot', (
    tester,
  ) async {
    await pumpPage(
      tester,
      fullResult(path: null, screenshot: false, status: 'HTTP_403_BLOCKED'),
      loader: (_) async => pixel,
    );
    expect(find.textContaining('chặn máy tự động (HTTP 403)'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('quick scans have no screenshot card', (tester) async {
    await pumpPage(
      tester,
      PredictionResponseDto.fromJson(predictionJson()).toEntity(),
      type: ScanType.quick,
    );
    expect(find.byType(CapturedScreenshotCard), findsNothing);
  });
}
