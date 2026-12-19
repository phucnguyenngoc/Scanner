import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'ios_probe.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return MaterialApp(
        title: 'DNScanner',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          colorSchemeSeed: const Color(0xff55e3ed),
          scaffoldBackgroundColor: const Color(0xff0d172c),
        ),
        home: const IosProbe(),
      );
    }
    return const MaterialApp(
      title: 'DNScanner',
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Color(0xff0d172c),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image(
                    image: AssetImage('assets/dnscanner_logo.png'),
                    width: 108,
                    height: 108,
                    excludeFromSemantics: true,
                  ),
                  SizedBox(height: 20),
                  Text(
                    'DNScanner',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Bản thử nghiệm Flutter',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xffb8cee6), fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
