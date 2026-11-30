import 'package:flutter/material.dart';

/// Application root.
final class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'VidGlass',
        theme: ThemeData(colorSchemeSeed: Colors.blue, useMaterial3: true),
        home: Scaffold(
          appBar: AppBar(title: const Text('VidGlass')),
          body: const Center(child: Text('Ready to download videos')),
        ),
      );
}
