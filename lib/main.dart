import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/di/app_dependencies.dart';
import 'core/di/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dependencies = await AppDependencies.create();
  runApp(ProviderScope(
    overrides: [dependenciesProvider.overrideWithValue(dependencies)],
    child: const App(), // your existing root widget
  ));
}
