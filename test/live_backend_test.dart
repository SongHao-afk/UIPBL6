import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_pbl6/src/core/config/app_config.dart';
import 'package:flutter_pbl6/src/core/network/dio_client.dart';
import 'package:flutter_pbl6/src/module/phishing/data/api/phishing_api.dart';
import 'package:flutter_pbl6/src/module/phishing/data/datasource/phishing_remote_data_source.dart';
import 'package:flutter_pbl6/src/module/phishing/data/repository/phishing_repository_impl.dart';
import 'package:flutter_pbl6/src/module/phishing/domain/entity/scan_job.dart';

// Opt in only. This uses real weights and visits example.org on the backend.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const live = bool.fromEnvironment('RUN_LIVE_UPIG');
  test(
    'real checkpoint: health, model, Quick Scan and Full Scan',
    () async {
      // The widget test binding replaces every HTTP response with a synthetic 400.
      // Restore real HTTP only for this explicitly enabled integration test.
      final previous = HttpOverrides.current;
      HttpOverrides.global = null;
      addTearDown(() => HttpOverrides.global = previous);
      await AppConfig.load();
      final url = AppConfig.baseUrl;
      final dio = createDio(url);
      addTearDown(() => dio.close(force: true));
      final repo = PhishingRepositoryImpl(
        PhishingRemoteDataSource(PhishingApi(dio)),
      );
      final health = await repo.health();
      expect(health.modelLoaded, isTrue, reason: health.modelError);
      final model = await repo.model();
      expect(model.ready, isTrue);
      final quick = await repo.predict('https://example.org');
      expect(quick.probability, inInclusiveRange(0, 1));
      expect(quick.threshold, model.thresholds[quick.mode.wire]);
      expect(quick.features.html, isFalse);
      var job = await repo.start('https://example.org');
      final deadline = DateTime.now().add(AppConfig.scanTimeout);
      while (job.status == JobStatus.queued ||
          job.status == JobStatus.running) {
        if (DateTime.now().isAfter(deadline)) {
          fail('Live scan exceeded deadline');
        }
        await Future<void>.delayed(AppConfig.pollInterval);
        job = await repo.status(job.id);
      }
      expect(job.status, JobStatus.completed, reason: job.error);
      expect(job.result, isNotNull);
      expect(job.result!.threshold, model.thresholds[job.result!.mode.wire]);
      final result = job.result!;
      if (result.screenshotUrl case final path?) {
        expect(await repo.screenshot(path), isNotEmpty);
      }
      if (result.explanationUrl case final path?) {
        // A pending explanation is valid. RAG runs separately after the scan.
        await repo.explanation(path);
      }
      // Diagnostic evidence of genuine responses, only for the public test URL.
      // ignore: avoid_print
      print(
        'LIVE U-PIG epoch=${model.epoch} device=${model.device}; quick=${quick.label.wire} p=${quick.probability} threshold=${quick.threshold}; full=${job.result!.label.wire} p=${job.result!.probability} mode=${job.result!.mode.wire} threshold=${job.result!.threshold}; capture=${job.result!.htmlStatus}/${job.result!.screenshotStatus}',
      );
    },
    skip: !live,
    timeout: const Timeout(Duration(minutes: 20)),
  );
}
