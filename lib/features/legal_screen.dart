import 'package:flutter/material.dart';
import '../core/theme.dart';

class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key, required this.title, required this.text});
  final String title, text;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title, style: serif(24))),
        body: SelectionArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            children: [Text(text.trim(), style: const TextStyle(height: 1.55, fontSize: 15))],
          ),
        ),
      );
}
