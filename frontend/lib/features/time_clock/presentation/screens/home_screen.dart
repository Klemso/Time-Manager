import 'package:flutter/material.dart';
import '../widgets/clock_widget.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      child: ClockWidget(),
    );
  }
}