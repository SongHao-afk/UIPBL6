import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_pbl6/src/core/app/app.dart';
import 'package:flutter_pbl6/src/core/di/injection.dart';
import 'package:flutter_pbl6/src/module/phishing/domain/repository/phishing_repository.dart';
import 'scan_cubit_test.dart' show TestApi;

void main() {
  for (final width in [320.0, 390.0, 1280.0]) {
    for (final theme in ['dark', 'light']) {
      testWidgets('scanner fits $width pixels in $theme theme', (tester) async {
        SharedPreferences.setMockInitialValues({'upig.theme': theme});
        await configureDependencies();
        await locator.unregister<PhishingRepository>();
        locator.registerSingleton<PhishingRepository>(TestApi());
        addTearDown(() => locator.reset());
        tester.view.physicalSize = Size(width, width > 800 ? 900 : 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        // Optional local screenshots use an installed font; normal tests are portable.
        const capture = bool.fromEnvironment('CAPTURE_UI');
        if (capture && Platform.isWindows) {
          await tester.runAsync(() async {
            final materialIcons = FontLoader('MaterialIcons')
              ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
            await materialIcons.load();
            final font = File('C:/Windows/Fonts/segoeui.ttf');
            if (await font.exists()) {
              final loader = FontLoader('Roboto')
                ..addFont(
                  Future.value(ByteData.sublistView(await font.readAsBytes())),
                );
              await loader.load();
            }
          });
        }
        final boundaryKey = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(key: boundaryKey, child: const UPigApp()),
        );
        await tester.pumpAndSettle();
        expect(find.text('Quick Scan'), findsNothing);
        expect(find.text('Quét toàn bộ trang'), findsOneWidget);
        expect(find.text('Kiểm tra trang web'), findsOneWidget);
        expect(tester.takeException(), isNull);

        if (capture) {
          await capturePage(
            tester,
            boundaryKey,
            'scanner-${width.toInt()}-$theme',
          );
        }

        // Exercise long URL input and a larger accessibility text size as well.
        await tester.enterText(
          find.byType(TextField).hitTestable().first,
          'https://example.org/a/long/path?query=example',
        );
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Cài đặt').hitTestable());
        await tester.pumpAndSettle();
        expect(find.text('Máy chủ phân tích'), findsOneWidget);
        expect(find.byType(TextField).hitTestable(), findsNothing);
        expect(tester.takeException(), isNull);
        tester.platformDispatcher.clearTextScaleFactorTestValue();
        await tester.pumpAndSettle();
        if (capture) {
          await capturePage(
            tester,
            boundaryKey,
            'settings-${width.toInt()}-$theme',
          );
        }
        await tester.tap(find.text('Lịch sử').hitTestable());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (capture) {
          await capturePage(
            tester,
            boundaryKey,
            'history-${width.toInt()}-$theme',
          );
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}

Future<void> capturePage(
  WidgetTester tester,
  GlobalKey key,
  String name,
) async {
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final directory = Directory('build/ui-preview');
    await directory.create(recursive: true);
    await File(
      '${directory.path}/$name.png',
    ).writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}
