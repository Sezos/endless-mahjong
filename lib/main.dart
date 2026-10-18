import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/app.dart';
import 'app/screenshot_harness.dart';
import 'app/state/save_data.dart';
import 'core/remote_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  final store = PrefsSaveStore();
  final data = SaveData.decode(await store.read());
  // Screenshot and store-capture runs open one screen directly (lib/app/screenshot_harness.dart).
  const start = String.fromEnvironment('EM_START');
  ScreenshotHarness.prepare(start, data, DateTime.now());
  // Bundled defaults now; the remote file is fetched by the remote-config service (Task 15).
  final services = AppServices.create(data: data, store: store, config: RemoteConfig.defaults());
  services.game.restore();
  runApp(MahjongApp(services: services, start: start));
}
