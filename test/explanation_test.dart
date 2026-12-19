import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_pbl6/src/module/phishing/data/model/prediction_response_dto.dart';
import 'package:flutter_pbl6/src/module/phishing/data/model/scan_explanation_dto.dart';
import 'package:flutter_pbl6/src/module/phishing/domain/entity/prediction_result.dart';
import 'package:flutter_pbl6/src/module/phishing/domain/entity/scan_explanation.dart';
import 'package:flutter_pbl6/src/module/phishing/domain/entity/scan_failure.dart';
import 'package:flutter_pbl6/src/module/phishing/presentation/pages/scan_result_page.dart';
import 'package:flutter_pbl6/src/module/phishing/presentation/widgets/explanation_card.dart';
import 'fixtures.dart';

const scanId = '0123456789abcdef0123456789abcdef';
const explanationPath = '/api/v1/scans/$scanId/explanation';

Map<String, dynamic> explanationJson({bool sources = true}) => {
  'schema_version': 'upig-explanation-v2',
  'label': 'PHISHING',
  'level': 'high',
  'headline': 'Nhiều khả năng là trang lừa đảo',
  'summary': 'Mức nghi ngờ: cao.',
  'reasons': [
    {
      'id': 'S1',
      'code': 'investment',
      'title': 'Mời đầu tư, hứa lợi nhuận',
      'seen': 'Trang viết: “Earn up to 12% profit every week.”',
      'influence': 'strong',
      'why': 'Nạp tiền xong thường không rút ra được.',
      'source': sources
          ? {
              'title': 'Investment Scams',
              'url': 'https://consumer.ftc.gov/articles/investment-scams',
              'quote': 'Only scammers guarantee profits.',
              'text': 'Chỉ kẻ lừa đảo mới cam kết lợi nhuận.',
            }
          : null,
    },
    {'title': '   '},
  ],
  'facts': [
    {
      'title': 'Kéo bạn sang nhắn Telegram',
      'seen': 'Đường dẫn tới: t.me/trade_ai_bot',
      'influence': null,
      'why': 'Nhắn riêng thì khó bị lần ra.',
      'source': {'title': 'Bad', 'url': 'javascript:alert(1)', 'text': 'x'},
    },
  ],
  'advice': ['Không nạp tiền, không chuyển khoản.'],
  'if_harmed': 'Nếu lỡ nhập mật khẩu: đổi ngay.',
  'advice_source': null,
  'technical': [
    {'label': 'Điểm nghi ngờ của mô hình', 'value': 'trên 99,99%'},
    {'label': 'Thiếu giá trị'},
  ],
  'notes': ['Câu trích do qwen2.5:3b-instruct dịch từ tài liệu gốc.'],
};

Map<String, dynamic> completedJson({bool sources = true, String? error}) => {
  'scan_id': scanId,
  'status': 'completed',
  'error': error,
  'reason': null,
  'explanation': explanationJson(sources: sources),
};

PredictionResult fullResult({String? path = explanationPath}) =>
    PredictionResponseDto.fromJson({
      ...predictionJson(),
      'mode': 'full',
      'features_used': {'url': true, 'html': true, 'screenshot': true},
      'explanation_url': ?path,
    }).toEntity();

Future<void> pumpCard(
  WidgetTester tester,
  PredictionResult result,
  ExplanationLoader? loader, {
  Duration maxWait = const Duration(minutes: 5),
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: ExplanationCard(
            key: UniqueKey(), // a fresh card (and poll) for every pump
            result: result,
            loader: loader,
            pollInterval: const Duration(milliseconds: 10),
            maxWait: maxWait,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  test(
    'explanation path is parsed, kept in history, and must be our API path',
    () {
      expect(fullResult().explanationUrl, explanationPath);
      expect(
        PredictionResponseDto(fullResult()).toJson()['explanation_url'],
        explanationPath,
      );
      expect(fullResult(path: 'https://evil.example/x').explanationUrl, isNull);
      expect(fullResult(path: null).explanationUrl, isNull);
    },
  );

  test('explanation response keeps safe fields only', () {
    final body = ScanExplanationDto.fromJson(completedJson()).body!;
    expect(body.level, SuspicionLevel.high);
    expect(body.reasons, hasLength(1));
    expect(body.reasons.single.influence, 'strong');
    expect(body.reasons.single.source!.url, contains('consumer.ftc.gov'));
    expect(body.facts.single.source, isNull); // not a web link
    expect(body.technical, hasLength(1));
    final early = ScanExplanationDto.fromJson({
      'status': 'running',
      'explanation': explanationJson(sources: false),
    });
    expect(early.pending, isTrue);
    expect(early.body!.reasons.single.source, isNull);
    final off = ScanExplanationDto.fromJson({
      'status': 'unavailable',
      'reason': 'XAI is not available for this scan (FAILED)',
    });
    expect(off.body, isNull);
    expect(off.reason, contains('FAILED'));
    for (final bad in [
      {'status': 'completed'},
      {
        'status': 'completed',
        'explanation': {
          'points': [
            {'text': 'v1'},
          ],
        },
      },
      {'status': 'done'},
    ]) {
      expect(() => ScanExplanationDto.fromJson(bad), throwsFormatException);
    }
  });

  testWidgets('card explains at once, then adds the sources', (tester) async {
    var calls = 0;
    await pumpCard(tester, fullResult(), (path) async {
      expect(path, explanationPath);
      calls++;
      return ScanExplanationDto.fromJson(
        calls < 3
            ? {
                'status': 'running',
                'explanation': explanationJson(sources: false),
              }
            : completedJson(),
      );
    });
    expect(find.text('Nhiều khả năng là trang lừa đảo'), findsOneWidget);
    expect(find.text('Dấu hiệu khiến trang bị nghi ngờ'), findsOneWidget);
    expect(find.textContaining('Earn up to 12% profit'), findsOneWidget);
    expect(find.text('Trang này còn có'), findsOneWidget);
    expect(find.text('Bạn nên làm gì'), findsOneWidget);
    expect(find.textContaining('Đang tìm nguồn'), findsOneWidget);
    expect(find.textContaining('Nguồn: '), findsNothing);
    await tester.pump(const Duration(milliseconds: 15));
    await tester.pump(const Duration(milliseconds: 15));
    await tester.pump();
    expect(calls, 3);
    expect(
      find.text('“Chỉ kẻ lừa đảo mới cam kết lợi nhuận.”'),
      findsOneWidget,
    );
    expect(find.text('Nguồn: Investment Scams'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await tester.pump(const Duration(milliseconds: 50));
    expect(calls, 3); // no polling once completed

    // numbers stay closed until asked for
    expect(find.textContaining('99,99%'), findsNothing);
    await tester.ensureVisible(find.text('Chi tiết kỹ thuật'));
    await tester.tap(find.text('Chi tiết kỹ thuật'));
    await tester.pumpAndSettle();
    expect(find.textContaining('99,99%'), findsOneWidget);
    expect(find.textContaining('Only scammers guarantee'), findsOneWidget);
    expect(find.textContaining('qwen2.5:3b-instruct dịch'), findsOneWidget);
  });

  testWidgets('the explanation stays when the sources fail', (tester) async {
    await pumpCard(
      tester,
      fullResult(),
      (_) async => ScanExplanationDto.fromJson(
        completedJson(sources: false, error: 'ConnectionError: refused'),
      ),
    );
    expect(find.text('Nhiều khả năng là trang lừa đảo'), findsOneWidget);
    expect(find.textContaining('Chưa lấy được nguồn'), findsOneWidget);
    expect(find.textContaining('ConnectionError'), findsNothing);
    await tester.ensureVisible(find.text('Chi tiết kỹ thuật'));
    await tester.tap(find.text('Chi tiết kỹ thuật'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ConnectionError'), findsOneWidget);

    var calls = 0;
    await pumpCard(tester, fullResult(), (_) async {
      if (++calls > 1) throw const ScanFailure(FailureKind.network, 'offline');
      return ScanExplanationDto.fromJson({
        'status': 'running',
        'explanation': explanationJson(sources: false),
      });
    });
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 15));
    }
    expect(calls, 5);
    expect(find.text('Nhiều khả năng là trang lừa đảo'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets(
    'benign from the address alone is amber but keeps benign headings',
    (tester) async {
      final json = {
        ...explanationJson(),
        'label': 'BENIGN',
        'level': 'medium',
        'headline': 'Chưa đủ thông tin để kết luận',
        'summary':
            'Hệ thống không đọc được nội dung và không chụp được ảnh trang exazmks.com.',
      };
      final completed = {...completedJson(), 'explanation': json};
      final body = ScanExplanationDto.fromJson(completed).body!;
      expect(body.benign, isTrue);
      expect(body.level, SuspicionLevel.medium);
      expect(
        ScanExplanationDto.fromJson(completedJson()).body!.benign,
        isFalse,
      );
      await pumpCard(
        tester,
        fullResult(),
        (_) async => ScanExplanationDto.fromJson(completed),
      );
      await tester.pump();
      expect(find.text('Chưa đủ thông tin để kết luận'), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      expect(find.text('Vì sao chưa thấy đáng ngờ'), findsOneWidget);
      expect(find.text('Dấu hiệu khiến trang bị nghi ngờ'), findsNothing);
    },
  );

  testWidgets('card fits a narrow phone with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpCard(
      tester,
      fullResult(),
      (_) async => ScanExplanationDto.fromJson(completedJson()),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('expired, failed, unavailable and missing explanations', (
    tester,
  ) async {
    await pumpCard(
      tester,
      fullResult(),
      (_) async => throw const ScanFailure(FailureKind.notFound, 'Not found'),
    );
    expect(find.textContaining('đã hết hạn'), findsOneWidget);

    await pumpCard(
      tester,
      fullResult(),
      (_) async => ScanExplanationDto.fromJson({
        'status': 'failed',
        'error': 'TimeoutError: RAG took too long',
      }),
    );
    expect(find.textContaining('TimeoutError'), findsOneWidget);
    expect(find.textContaining('vẫn giữ nguyên'), findsOneWidget);

    await pumpCard(
      tester,
      fullResult(),
      (_) async => ScanExplanationDto.fromJson({
        'status': 'unavailable',
        'reason': 'XAI is not available for this scan (FAILED)',
      }),
    );
    expect(find.textContaining('XAI is not available'), findsOneWidget);

    await pumpCard(tester, fullResult(path: null), (_) async {
      throw StateError('must not be called');
    });
    expect(find.textContaining('không có phần giải thích'), findsOneWidget);
  });

  testWidgets('card gives up after repeated errors or the time limit', (
    tester,
  ) async {
    var calls = 0;
    await pumpCard(tester, fullResult(), (_) async {
      calls++;
      throw const ScanFailure(FailureKind.network, 'offline');
    });
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 15));
    }
    expect(calls, 4);
    expect(
      find.textContaining('Không tải được phần giải thích'),
      findsOneWidget,
    );

    await pumpCard(
      tester,
      fullResult(),
      (_) async => ScanExplanationDto.fromJson({'status': 'running'}),
      maxWait: Duration.zero,
    );
    await tester.pump(Duration.zero);
    expect(find.textContaining('chưa xong sau'), findsOneWidget);
  });

  testWidgets(
    'the explanation deadline covers a stalled GET and ignores late data',
    (tester) async {
      final pending = Completer<ScanExplanation>();
      await pumpCard(
        tester,
        fullResult(),
        (_) => pending.future,
        maxWait: const Duration(minutes: 10),
      );
      await tester.pump(const Duration(minutes: 6));
      expect(find.textContaining('Đang tạo phần giải thích'), findsOneWidget);
      await tester.pump(const Duration(minutes: 4));
      expect(find.textContaining('chưa xong sau 10 phút'), findsOneWidget);
      pending.complete(ScanExplanationDto.fromJson(completedJson()));
      await tester.pump();
      expect(find.textContaining('chưa xong sau 10 phút'), findsOneWidget);
    },
  );

  testWidgets('result page shows the explanation after the brand card', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 5000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: ScanResultPage(
          result: fullResult(),
          type: ScanType.full,
          screenshotLoader: (_) async => throw StateError('no screenshot'),
          explanationLoader: (_) async =>
              ScanExplanationDto.fromJson(completedJson()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Giải thích kết quả'), findsOneWidget);
    expect(find.text('Nhiều khả năng là trang lừa đảo'), findsOneWidget);
    final brand = tester.getTopLeft(find.byType(ExplanationCard)).dy;
    expect(brand, greaterThan(0));
  });
}
