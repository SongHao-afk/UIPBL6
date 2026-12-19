import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_pbl6/src/module/phishing/data/datasource/phishing_local_data_source.dart';
import 'package:flutter_pbl6/src/module/phishing/data/model/prediction_response_dto.dart';
import 'package:flutter_pbl6/src/module/phishing/data/model/scan_job_dto.dart';
import 'package:flutter_pbl6/src/module/phishing/domain/entity/prediction_result.dart';
import 'package:flutter_pbl6/src/module/phishing/domain/entity/scan_history_item.dart';
import 'package:flutter_pbl6/src/module/phishing/presentation/pages/scan_result_page.dart';
import 'package:flutter_pbl6/src/module/phishing/presentation/widgets/brand_analysis_card.dart';
import 'fixtures.dart';

Map<String, dynamic> discovery(String status, Map<String, dynamic> fields) => {
  ...predictionJson(),
  'brand_analysis': {
    'provider': 'brand_discovery',
    'status': status,
    'identity_verified': false,
    'site_host': 'shop.example.org',
    'scope': 'PAGE',
    'bkb': {
      'status': 'NOT_CHECKED',
      'classification_reason': 'BIR_NOT_CONFIGURED',
    },
    ...fields,
  },
};

const onePixelPng =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

const shop = {
  'brand_id': 'lookup:Q1',
  'name': 'Local Shop',
  'domains': ['shop.example.org'],
  'match_sources': ['bkb_domain', 'page_claim'],
  'domain_in_bkb': true,
};

Future<void> showCard(
  WidgetTester tester,
  PredictionResult result, {
  Brightness brightness = Brightness.light,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(brightness: brightness),
      home: Scaffold(
        body: SingleChildScrollView(child: BrandAnalysisCard(result: result)),
      ),
    ),
  );
}

void main() {
  test(
    'completed scan preserves discovery evidence in history without external images',
    () async {
      final job = ScanJobDto.fromJson({
        ...jobJson('completed'),
        'result': discovery('POSSIBLE_EXISTING', {
          'site_name': 'Local Shop',
          'site_name_source': 'meta:og:site_name',
          'candidates': [shop],
          'logos': [
            {'url': 'https://untrusted.example.org/image.png'},
          ],
          'sources': ['https://untrusted.example.org/'],
        }),
      }).toEntity();
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final history = PhishingLocalDataSource(prefs);
      await history.save(
        ScanHistoryItem(
          id: 'discovery',
          result: job.result!,
          type: ScanType.full,
          date: DateTime.utc(2026),
        ),
      );
      final result = (await history.load()).single.result;
      final brand = result.brandAnalysis!;
      expect(brand.status, 'POSSIBLE_EXISTING');
      expect(brand.logos, isEmpty);
      expect(brand.sources, isEmpty);
      final data = brand.discovery!;
      expect(data.siteHost, 'shop.example.org');
      expect(data.classificationReason, 'BIR_NOT_CONFIGURED');
      expect(data.candidates.single.domainInBkb, isTrue);
      expect(data.candidates.single.matchSources, contains('page_claim'));
      final saved =
          PredictionResponseDto(result).toJson()['brand_analysis'] as Map;
      expect(saved['site_name_source'], 'meta:og:site_name');
      expect(saved['identity_verified'], false);
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets('multiple candidates fit narrow screens in $brightness', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final json = discovery('POSSIBLE_EXISTING', {
        'site_name': 'Local Shop',
        'candidates': [
          shop,
          {
            ...shop,
            'brand_id': 'lookup:Q2',
            'name': 'Shop Plus',
            'match_sources': ['page_claim'],
            'domains': ['very-long-domain-for-shop-plus.example.org'],
            'domain_in_bkb': false,
          },
        ],
      });
      await showCard(
        tester,
        PredictionResponseDto.fromJson(json).toEntity(),
        brightness: brightness,
      );
      expect(find.text('Thương hiệu'), findsOneWidget);
      expect(find.text('Local Shop'), findsOneWidget);
      expect(find.text('Tên miền khớp với kho'), findsOneWidget);
      expect(find.text('Tên miền chính thức'), findsNothing);
      expect(find.text('Máy chủ chưa bật mô hình này'), findsOneWidget);
      final more = find.textContaining('Xem thêm 1');
      await tester.ensureVisible(more);
      await tester.tap(more);
      await tester.pumpAndSettle();
      expect(find.text('Shop Plus'), findsOneWidget);
      expect(find.text('Tên miền chưa khớp với kho'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  // Values of a real scan of https://github.com/login with the remote BIR server.
  Map<String, dynamic> github() {
    Map<String, dynamic> row(String id, String name, List<String> sources) => {
      'brand_id': id,
      'name': name,
      'match_sources': sources,
      'domains': ['github.com'],
      'domain_in_bkb': true,
    };
    return discovery('POSSIBLE_EXISTING', {
      'site_host': 'www.github.com',
      'site_name': 'GitHub',
      'site_name_source': 'meta:og:site_name',
      'logos': [
        {'data_uri': onePixelPng, 'content_type': 'image/png'},
      ],
      'logo_brand_id': 'lookup:Q28771536',
      'candidates': [
        row('lookup:Q28771536', 'GitHub Inc.', ['bir', 'remote', 'bkb_domain']),
        row('lookup:Q364', 'GitHub', ['bir', 'remote', 'bkb_domain']),
        row('lookup:Q106211728', 'Easybase', ['bkb_domain']),
      ],
      'bkb': {
        'status': 'POSSIBLE_EXISTING',
        'classification_reason': 'REMOTE_BIR',
        'brand_id': 'lookup:Q28771536',
        'brand_name': 'GitHub Inc.',
      },
    })..['url'] = 'https://github.com/login';
  }

  testWidgets('remote BIR verdict and logo survive the history round-trip', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final saved = PredictionResponseDto.fromJson(github()).toJson();
    await showCard(tester, PredictionResponseDto.fromJson(saved).toEntity());
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('GitHub Inc.'), findsOneWidget);
    expect(find.text('Tên miền khớp với kho'), findsOneWidget);
    expect(find.text('Nhận ra GitHub Inc.'), findsOneWidget);
    expect(find.text('Easybase'), findsNothing);
    // Only "www." differs from the scanned address: nothing to point out.
    expect(find.text('Tên miền đã đối chiếu'), findsNothing);
    await tester.tap(find.textContaining('Xem thêm 2'));
    await tester.pumpAndSettle();
    expect(find.text('Easybase'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the brand owning the domain is shown before other hints', (
    tester,
  ) async {
    final json = github();
    final brand = json['brand_analysis'] as Map;
    brand['candidates'] = [
      {
        'brand_id': 'lookup:Q483959',
        'name': 'PayPal',
        'match_sources': ['bir', 'remote'],
        'domains': ['paypal.com'],
        'domain_in_bkb': false,
      },
      (brand['candidates'] as List).first,
    ];
    await showCard(tester, PredictionResponseDto.fromJson(json).toEntity());
    expect(find.text('GitHub Inc.'), findsOneWidget);
    expect(find.text('PayPal'), findsNothing);
    expect(find.textContaining('có thể chưa đầy đủ'), findsOneWidget);
  });

  testWidgets('a brand on a foreign domain is named without its logo check', (
    tester,
  ) async {
    final json = discovery('POSSIBLE_EXISTING', {
      'candidates': [
        {
          'brand_id': 'lookup:Q483959',
          'name': 'PayPal',
          'match_sources': ['bir', 'remote', 'page_claim'],
          'domains': ['paypal.com'],
          'domain_in_bkb': false,
        },
      ],
      'bkb': {
        'status': 'POSSIBLE_EXISTING',
        'classification_reason': 'REMOTE_BIR',
        'brand_name': 'PayPal',
      },
    });
    await showCard(tester, PredictionResponseDto.fromJson(json).toEntity());
    expect(find.text('PayPal'), findsOneWidget);
    expect(find.text('Tên miền chưa khớp với kho'), findsOneWidget);
    expect(find.text('paypal.com'), findsOneWidget);
    expect(find.text('Nhận ra PayPal'), findsOneWidget);
    // Scanned example.com, compared shop.example.org after a redirect.
    expect(find.text('Tên miền đã đối chiếu'), findsOneWidget);
  });

  testWidgets('a brand BIR names outside the store is not called "not found"', (
    tester,
  ) async {
    final json = discovery('NOT_FOUND', {
      'bkb': {
        'status': 'POSSIBLE_EXISTING',
        'classification_reason': 'REMOTE_BIR',
        'brand_id': null,
        'brand_name': 'Python',
      },
    });
    await showCard(tester, PredictionResponseDto.fromJson(json).toEntity());
    expect(find.text('Python'), findsOneWidget);
    expect(find.text('Chưa khớp mục nào trong kho'), findsOneWidget);
    expect(find.text('Chưa tìm thấy thương hiệu phù hợp'), findsNothing);
  });

  for (final (status, reason, text) in [
    ('NOT_FOUND', 'REMOTE_BIR', 'Không tìm thấy thương hiệu này trong kho'),
    ('NOT_CHECKED', 'REMOTE_BIR', 'Chưa đủ căn cứ để kết luận'),
    ('NOT_CHECKED', 'REMOTE_BUSY', 'đang bận'),
    ('NOT_CHECKED', 'REMOTE_NOT_VERIFIED', 'không nhận diện được trang này'),
    ('NOT_CHECKED', 'REMOTE_UNAVAILABLE', 'Không kết nối được'),
    ('NOT_CHECKED', 'REMOTE_RESULT_MISMATCH', 'kết quả không dùng được'),
    ('NOT_CHECKED', 'URL_ONLY', 'chưa lấy được nội dung trang'),
  ]) {
    testWidgets('BIR line for $reason / $status', (tester) async {
      final json = discovery('NEEDS_VERIFICATION', {
        'site_name': 'New Shop',
        'bkb': {'status': status, 'classification_reason': reason},
      });
      await showCard(tester, PredictionResponseDto.fromJson(json).toEntity());
      expect(find.text('Chưa có trong kho thương hiệu'), findsOneWidget);
      expect(find.text('Mô hình BIR'), findsOneWidget);
      expect(find.textContaining(text), findsOneWidget);
    });
  }

  testWidgets(
    'unmatched profile is displayed as a website claim after reload',
    (tester) async {
      final dto = PredictionResponseDto.fromJson(
        discovery('NEEDS_VERIFICATION', {
          'site_name': 'New Shop',
          'site_name_source': 'html:title',
          'candidate_profile': {
            'description_hint': 'Local bookstore',
            'industry_hint': 'Retail',
          },
          'discovery_status':
              'EVIDENCE_COLLECTED_NEEDS_INDEPENDENT_VERIFICATION',
        }),
      );
      await showCard(
        tester,
        PredictionResponseDto.fromJson(dto.toJson()).toEntity(),
      );
      expect(find.text('New Shop'), findsOneWidget);
      expect(find.textContaining('tiêu đề trang'), findsOneWidget);
      expect(find.textContaining('Retail'), findsOneWidget);
      expect(find.text('Local bookstore'), findsOneWidget);
      expect(find.textContaining('chưa xác minh'), findsWidgets);
      expect(find.text('Tên miền chính thức'), findsNothing);
    },
  );

  testWidgets('no page, unavailable and disabled are distinct outcomes', (
    tester,
  ) async {
    final urlOnly = discovery('NOT_FOUND', {
      'scope': 'URL_ONLY',
      'candidates': [null, 4, {}],
    });
    await showCard(tester, PredictionResponseDto.fromJson(urlOnly).toEntity());
    expect(find.textContaining('Chỉ đối chiếu địa chỉ web'), findsOneWidget);
    expect(find.text('Chưa tìm thấy thương hiệu phù hợp'), findsOneWidget);
    final unavailable = discovery('UNAVAILABLE', {});
    await showCard(
      tester,
      PredictionResponseDto.fromJson(unavailable).toEntity(),
    );
    expect(find.textContaining('Kết quả BENIGN của U-PIG'), findsOneWidget);
    expect(find.text('Chưa tìm thấy thương hiệu phù hợp'), findsNothing);
    await tester.pumpWidget(
      MaterialApp(
        home: ScanResultPage(
          result: PredictionResponseDto.fromJson(predictionJson()).toEntity(),
          type: ScanType.quick,
        ),
      ),
    );
    expect(find.byType(BrandAnalysisCard), findsNothing);
  });
}
