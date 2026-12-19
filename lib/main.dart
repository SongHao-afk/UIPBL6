import 'package:flutter/material.dart';
import 'src/core/app/app.dart';
import 'src/core/di/injection.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await configureDependencies();
    runApp(const UPigApp());
  } catch (_) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: SafeArea(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Center(
                child: Text(
                  'U-PIG không khởi động được. Kiểm tra cấu hình máy chủ trong .env và bộ nhớ máy, rồi mở lại.',
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
