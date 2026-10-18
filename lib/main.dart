import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/app.dart';
import 'app/state/save_data.dart';
import 'core/remote_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  final store = PrefsSaveStore();
  final data = SaveData.decode(await store.read());
  // Bundled defaults now; the remote file is fetched by the remote-config service (Task 15).
  final services = AppServices.create(data: data, store: store, config: RemoteConfig.defaults());
  services.game.restore();
  runApp(MahjongApp(services: services));
}
