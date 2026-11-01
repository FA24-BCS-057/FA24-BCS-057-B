import 'package:flutter/material.dart';
import 'student_card_screen.dart';

void main() {
  runApp(const SamiyaStudentCardApp());
}

class SamiyaStudentCardApp extends StatelessWidget {
  const SamiyaStudentCardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'COMSATS Student ID - FA24-BCS-057',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1D4ED8),
          brightness: Brightness.light,
        ),
        fontFamily: 'Roboto',
      ),
      home: const StudentCardScreen(),
    );
  }
}
