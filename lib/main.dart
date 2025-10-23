import 'package:flutter/material.dart';
import 'scanning_module/scanning_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Answer Sheet Scanner',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const ScanningPage(),
    );
  }
}
