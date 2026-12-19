import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_pbl6/src/core/app/app.dart';
import 'package:flutter_pbl6/src/core/di/injection.dart';
import 'package:flutter_pbl6/src/core/config/settings_cubit.dart';
import 'package:flutter_pbl6/src/module/phishing/domain/repository/phishing_repository.dart';
import 'scan_cubit_test.dart' show TestApi;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    dotenv.loadFromString(
      envString:
          'APP_API_BASE_URL=https://api.example.org\nAPP_API_KEY=widget-test-secret\nAPP_ALLOW_HTTP=false',
    );
    SharedPreferences.setMockInitialValues({});
    await configureDependencies();
    await locator.unregister<PhishingRepository>();
    locator.registerSingleton<PhishingRepository>(TestApi());
  });
  tearDown(() => locator.reset());
  testWidgets('settings shows service status without a server or key editor', (
    tester,
  ) async {
    await tester.pumpWidget(const UPigApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Cài đặt ứng dụng'));
    await tester.pumpAndSettle();
    expect(find.text('Máy chủ phân tích'), findsOneWidget);
    expect(find.byKey(const ValueKey('server-address-input')), findsNothing);
    expect(find.byType(TextField).hitTestable(), findsNothing);
    expect(find.text('Save & connect'), findsNothing);
    expect(find.text('Use default server'), findsNothing);
    expect(find.textContaining('widget-test-secret'), findsNothing);
    final refresh = find.text('Kiểm tra kết nối');
    await Scrollable.ensureVisible(tester.element(refresh), alignment: .5);
    await tester.pumpAndSettle();
    await tester.tap(refresh);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('history and offstage tabs fit a short landscape viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(740, 320);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const UPigApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lịch sử'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextField).hitTestable());
    await tester.pump();
    tester.view.viewInsets = const FakeViewPadding(bottom: 130);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  test('settings persist appearance', () async {
    final settings = locator<SettingsCubit>();
    await settings.setTheme(ThemeMode.light);
    expect(settings.state.theme, ThemeMode.light);
    expect(
      (await SharedPreferences.getInstance()).getString('upig.theme'),
      'light',
    );
    await settings.close();
  });
  testWidgets('one app navigates scanner history and settings at phone width', (
    tester,
  ) async {
    tester.view.reset();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const UPigApp());
    await tester.pumpAndSettle();
    expect(find.text('Kiểm tra trang web'), findsOneWidget);
    await tester.tap(find.text('Lịch sử'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa có lần quét nào'), findsOneWidget);
    await tester.tap(find.text('Cài đặt'));
    await tester.pumpAndSettle();
    expect(find.text('Máy chủ phân tích'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
