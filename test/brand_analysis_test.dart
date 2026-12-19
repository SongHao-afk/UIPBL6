import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_pbl6/src/module/phishing/data/model/prediction_response_dto.dart';
import 'package:flutter_pbl6/src/module/phishing/data/model/scan_job_dto.dart';
import 'package:flutter_pbl6/src/module/phishing/data/datasource/phishing_local_data_source.dart';
import 'package:flutter_pbl6/src/module/phishing/domain/entity/scan_history_item.dart';
import 'package:flutter_pbl6/src/module/phishing/domain/entity/scan_job.dart';
import 'scan_cubit_test.dart' show TestApi, TestHistory, makeScan;
import 'package:flutter_pbl6/src/module/phishing/domain/entity/prediction_result.dart';
import 'package:flutter_pbl6/src/module/phishing/presentation/pages/scan_result_page.dart';
import 'package:flutter_pbl6/src/module/phishing/presentation/widgets/brand_analysis_card.dart';
import 'fixtures.dart';

class BrandedApi extends TestApi {
  bool includeBrand = true;
  @override
  Future<ScanJob> status(String id) async => ScanJobDto.fromJson({
    ...jobJson('completed'),
    'result': includeBrand ? branded('OFFICIAL_DOMAIN') : predictionJson(),
  }).toEntity();
}

Map<String, dynamic> branded(String status, {String label = 'PHISHING'}) => {
  ...predictionJson(),
  'prediction': label,
  'brand_analysis': {
    'status': status,
    'brand_name': 'Shopee',
    'organization': 'Sea Limited',
    'registered_domain': 'shopee.vn',
    'confidence': 'HIGH',
    'official_domains': ['shopee.vn'],
    'sources': ['https://shopee.vn/'],
    'logos': [],
  },
};

void main() {
  test(
    'history persists brand data and next scan clears the previous result',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final data = PhishingLocalDataSource(prefs);
      final result = PredictionResponseDto.fromJson(
        branded('OFFICIAL_DOMAIN'),
      ).toEntity();
      await data.save(
        ScanHistoryItem(
          id: 'brand',
          result: result,
          type: ScanType.full,
          date: DateTime.utc(2026),
        ),
      );
      final restored = await PhishingLocalDataSource(prefs).load();
      expect(restored.single.result.brandAnalysis!.brandName, 'Shopee');
      final api = BrandedApi();
      final cubit = makeScan(api, TestHistory());
      addTearDown(cubit.close);
      cubit.changeUrl('example.org');
      await cubit.submit();
      expect(cubit.state.result!.brandAnalysis!.status, 'OFFICIAL_DOMAIN');
      api.includeBrand = false;
      cubit.changeUrl('other.example.org');
      expect(cubit.state.result, isNull);
      final pending = cubit.submit();
      expect(cubit.state.result, isNull);
      await pending;
      expect(cubit.state.result!.brandAnalysis, isNull);
    },
  );
  test('nullable optional brand data preserves old results', () {
    expect(
      PredictionResponseDto.fromJson(predictionJson()).toEntity().brandAnalysis,
      isNull,
    );
    final dto = PredictionResponseDto.fromJson(branded('OFFICIAL_DOMAIN'));
    expect(dto.toEntity().brandAnalysis!.brandName, 'Shopee');
    expect(
      PredictionResponseDto.fromJson(
        dto.toJson(),
      ).toEntity().brandAnalysis!.status,
      'OFFICIAL_DOMAIN',
    );
    final job = ScanJobDto.fromJson({
      ...jobJson('completed'),
      'result': branded('OFFICIAL_DOMAIN'),
    }).toEntity();
    expect(job.result!.brandAnalysis!.organization, 'Sea Limited');
  });

  test('missing and malformed optional fields do not lose prediction', () {
    for (final value in [
      null,
      42,
      {
        'status': 'UNAVAILABLE',
        'logos': [null],
        'aliases': 1,
      },
    ]) {
      final result = PredictionResponseDto.fromJson({
        ...predictionJson(),
        'brand_analysis': value,
      }).toEntity();
      expect(result.label, PredictionLabel.benign);
    }
  });

  for (final brightness in Brightness.values) {
    testWidgets('phishing brand card works at narrow width in $brightness', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final json = branded('SUSPECTED_IMPERSONATION');
      (json['brand_analysis'] as Map)['registered_domain'] =
          '${'long-domain-' * 25}example.com';
      (json['brand_analysis'] as Map)['sources'] = [
        'https://shopee.vn/',
        'https://verified.example.org/${'long-source-path-' * 25}',
      ];
      final result = PredictionResponseDto.fromJson(json).toEntity();
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: Scaffold(
            body: SingleChildScrollView(
              child: BrandAnalysisCard(result: result),
            ),
          ),
        ),
      );
      expect(find.text('Shopee'), findsOneWidget);
      expect(find.text('Không phải tên miền chính thức'), findsNothing);
      expect(find.text('Có dấu hiệu mạo danh'), findsNothing);
      expect(
        find.textContaining('không thuộc danh sách chính thức'),
        findsNothing,
      );
      await tester.ensureVisible(find.text('Xem nguồn xác minh'));
      await tester.tap(find.text('Xem nguồn xác minh'));
      await tester.pumpAndSettle();
      expect(find.text('shopee.vn'), findsOneWidget);
      expect(find.text('https://shopee.vn/'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('benign shows supplemental brand card below model decision', (
    tester,
  ) async {
    final result = PredictionResponseDto.fromJson(
      branded('OFFICIAL_DOMAIN', label: 'BENIGN'),
    ).toEntity();
    await tester.pumpWidget(
      MaterialApp(
        home: ScanResultPage(result: result, type: ScanType.quick),
      ),
    );
    await tester.scrollUntilVisible(
      find.byType(BrandAnalysisCard),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byType(BrandAnalysisCard), findsOneWidget);
    expect(find.textContaining('Kết quả Phishing'), findsNothing);
  });

  testWidgets(
    'lookup failure retains phishing decision and displays fallback',
    (tester) async {
      final result = PredictionResponseDto.fromJson(
        branded('UNAVAILABLE'),
      ).toEntity();
      await tester.pumpWidget(
        MaterialApp(
          home: ScanResultPage(result: result, type: ScanType.quick),
        ),
      );
      expect(find.text('PHISHING'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Thông tin thương hiệu tạm thời không khả dụng'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text('Thông tin thương hiệu tạm thời không khả dụng'),
        findsOneWidget,
      );
    },
  );

  testWidgets('benign lookup error preserves benign wording', (tester) async {
    final result = PredictionResponseDto.fromJson(
      branded('UNAVAILABLE', label: 'BENIGN'),
    ).toEntity();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: BrandAnalysisCard(result: result)),
      ),
    );
    expect(
      find.textContaining('Kết quả BENIGN của U-PIG được giữ nguyên.'),
      findsOneWidget,
    );
    expect(find.textContaining('Kết quả Phishing'), findsNothing);
  });

  testWidgets(
    'official opinion without domain match is attributed to service',
    (tester) async {
      final json = branded('BRAND_IDENTIFIED', label: 'BENIGN');
      json['brand_analysis'] = <String, dynamic>{
        ...json['brand_analysis'] as Map<String, dynamic>,
        'is_official_site': true,
        'domain_in_official_list': false,
        'brand_name': 'Cadastro Ambiental Rural (CAR)',
        'official_domains': ['.gov.br', 'car.gov.br'],
      };
      final result = PredictionResponseDto.fromJson(json).toEntity();
      expect(result.brandAnalysis!.domainInOfficialList, isFalse);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BrandAnalysisCard(result: result),
            ),
          ),
        ),
      );
      expect(find.text('Dịch vụ tra cứu cho là chính thức'), findsOneWidget);
      expect(
        find.text('Chưa khớp danh sách tên miền chính thức'),
        findsOneWidget,
      );
      expect(find.text('Không phải tên miền chính thức'), findsNothing);
      final restored = PredictionResponseDto.fromJson(
        PredictionResponseDto(result).toJson(),
      ).toEntity();
      expect(restored.brandAnalysis!.domainInOfficialList, isFalse);
    },
  );

  testWidgets('official domain explains that U-PIG decision remains', (
    tester,
  ) async {
    final result = PredictionResponseDto.fromJson(
      branded('OFFICIAL_DOMAIN'),
    ).toEntity();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: BrandAnalysisCard(result: result)),
      ),
    );
    expect(find.text('Tên miền chính thức'), findsNWidgets(2));
    expect(
      find.textContaining('Kết quả Phishing của U-PIG được giữ nguyên.'),
      findsOneWidget,
    );
    expect(find.text('Có dấu hiệu mạo danh'), findsNothing);
    expect(find.byIcon(Icons.business_outlined), findsOneWidget);
  });

  testWidgets('broken logo renders a placeholder and keeps brand information', (
    tester,
  ) async {
    final json = branded('BRAND_IDENTIFIED');
    (json['brand_analysis'] as Map)['logos'] = [
      {'data_uri': 'data:image/png;base64,AAAA', 'verified': false},
    ];
    final result = PredictionResponseDto.fromJson(json).toEntity();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: BrandAnalysisCard(result: result)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.business_outlined), findsOneWidget);
    expect(find.text('Shopee'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'nonofficial lookup keeps brand facts but hides the lookup reasoning',
    (tester) async {
      const reasoning =
          'Trang whatsapp-verify.blogspot.com tự nhận diện bằng thương hiệu WhatsApp nhưng sử dụng tên miền blogspot.com, không thuộc hệ thống tên miền chính thức của WhatsApp.';
      final json = branded('BRAND_IDENTIFIED');
      json['brand_analysis'] = <String, dynamic>{
        ...json['brand_analysis'] as Map<String, dynamic>,
        'brand_name': 'WhatsApp',
        'is_official_site': false,
        'reasoning': reasoning,
        'aliases': ['WhatsApp Messenger'],
        'official_domains': ['whatsapp.com', 'whatsapp.net'],
      };
      final result = PredictionResponseDto.fromJson(json).toEntity();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BrandAnalysisCard(result: result),
            ),
          ),
        ),
      );
      expect(find.text('Không phải tên miền chính thức'), findsNothing);
      expect(find.text(reasoning), findsNothing);
      expect(find.text('Căn cứ từ dịch vụ tra cứu'), findsNothing);
      expect(find.textContaining('chưa đủ căn cứ'), findsNothing);
      expect(find.text('whatsapp.com'), findsOneWidget);
      expect(find.text('Tên gọi khác: WhatsApp Messenger'), findsOneWidget);
      expect(find.byType(ExpansionTile), findsOneWidget);
      // Still stored with the scan, only not shown.
      expect(result.brandAnalysis!.reasoning, reasoning);
    },
  );

  testWidgets(
    'suspected impersonation shows brand facts without a verdict line',
    (tester) async {
      const reasoning =
          'Trang web sử dụng tên thương hiệu Roblox nhưng roblox.com.ss không phải tên miền chính thức roblox.com.';
      final json = branded('SUSPECTED_IMPERSONATION');
      json['brand_analysis'] = <String, dynamic>{
        ...json['brand_analysis'] as Map<String, dynamic>,
        'brand_name': 'Roblox',
        'is_official_site': false,
        'registered_domain': 'roblox.com.ss',
        'reasoning': reasoning,
        'official_domains': ['roblox.com'],
      };
      final result = PredictionResponseDto.fromJson(json).toEntity();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BrandAnalysisCard(result: result),
            ),
          ),
        ),
      );
      expect(find.text('Không phải tên miền chính thức'), findsNothing);
      expect(find.text('Có dấu hiệu mạo danh'), findsNothing);
      expect(find.text('Căn cứ từ dịch vụ tra cứu'), findsNothing);
      expect(find.text(reasoning), findsNothing);
      expect(find.text('Tên miền đăng ký: roblox.com.ss'), findsOneWidget);
      expect(find.text('roblox.com'), findsOneWidget);
    },
  );
}
