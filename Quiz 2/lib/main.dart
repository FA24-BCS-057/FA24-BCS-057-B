import 'package:flutter/material.dart';
import 'screens/patient_list_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MediCareDoctorApp());
}

class MediCareDoctorApp extends StatelessWidget {
  const MediCareDoctorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MediCare+ Doctor App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0284C7),
          brightness: Brightness.light,
        ),
        fontFamily: 'Roboto',
      ),
      home: const PatientListScreen(),
    );
  }
}
