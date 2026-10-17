import 'package:flutter/material.dart';
import '../../help/help_screen.dart';

export '../../help/help_screen.dart';

/// Geriye dönük uyumluluk için RoadAssistanceScreen, HelpScreen'i sunar
class RoadAssistanceScreen extends StatelessWidget {
  const RoadAssistanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const HelpScreen();
  }
}
