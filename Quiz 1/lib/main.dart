import 'package:flutter/material.dart';

void main() {
  runApp(const SamiyaQuiz1App());
}

class SamiyaQuiz1App extends StatelessWidget {
  final int initialDemoState;

  const SamiyaQuiz1App({super.key, this.initialDemoState = 0});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Quiz 1 - Student Registration Form',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0D9488),
          brightness: Brightness.light,
        ),
      ),
      home: RegistrationWidgetsScreen(initialStateMode: initialDemoState),
    );
  }
}

class RegistrationWidgetsScreen extends StatefulWidget {
  final int initialStateMode;

  const RegistrationWidgetsScreen({super.key, this.initialStateMode = 0});

  @override
  State<RegistrationWidgetsScreen> createState() =>
      _RegistrationWidgetsScreenState();
}

class _RegistrationWidgetsScreenState extends State<RegistrationWidgetsScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _regController = TextEditingController();

  String _selectedGender = 'Female';
  bool _hobbyReading = false;
  bool _hobbySports = false;

  // 6. Option List (2-3 options)
  final List<String> _sessionOptions = ['Morning Shift', 'Evening Shift', 'Weekend'];
  String _selectedSession = 'Morning Shift';

  // 7. Selection List (2-3 selectable items)
  final List<String> _courseItems = [
    'Mobile App Development',
    'Database Systems',
    'Software Engineering',
  ];
  final Set<String> _selectedCourses = {};

  // 8. Dropdown List (CS/IT/SE/AI)
  final List<String> _departments = ['CS', 'IT', 'SE', 'AI'];
  String _selectedDepartment = 'CS';

  String? _submittedSummary;

  @override
  void initState() {
    super.initState();
    if (widget.initialStateMode >= 1) {
      _nameController.text = 'Samiya';
      _regController.text = 'FA24-BCS-057';
      _selectedGender = 'Female';
      _hobbyReading = true;
      _hobbySports = true;
      _selectedSession = 'Morning Shift';
      _selectedCourses.addAll(['Mobile App Development', 'Database Systems']);
      _selectedDepartment = 'CS';
    }
    if (widget.initialStateMode == 2) {
      _buildSubmissionOutput();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _regController.dispose();
    super.dispose();
  }

  void _resetAllFields() {
    setState(() {
      _nameController.clear();
      _regController.clear();
      _selectedGender = 'Female';
      _hobbyReading = false;
      _hobbySports = false;
      _selectedSession = 'Morning Shift';
      _selectedCourses.clear();
      _selectedDepartment = 'CS';
      _submittedSummary = null;
    });
  }

  void _buildSubmissionOutput() {
    final name = _nameController.text.trim().isEmpty
        ? 'Not Provided'
        : _nameController.text.trim();
    final reg = _regController.text.trim().isEmpty
        ? 'Not Provided'
        : _regController.text.trim();
    final hobbies = <String>[
      if (_hobbyReading) 'Reading',
      if (_hobbySports) 'Sports',
    ];
    final hobbiesStr = hobbies.isEmpty ? 'None' : hobbies.join(', ');
    final coursesStr =
        _selectedCourses.isEmpty ? 'None' : _selectedCourses.join(', ');

    setState(() {
      _submittedSummary =
          'Name: $name  |  Reg No: $reg\n'
          'Gender: $_selectedGender  |  Dept: $_selectedDepartment\n'
          'Hobbies: $hobbiesStr  |  Session: $_selectedSession\n'
          'Selected Courses: $coursesStr';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: const Color(0xFF0F766E),
        foregroundColor: Colors.white,
        title: const Text(
          'CSC303 • Quiz 1 Basic UI Widgets',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // 1. Text - Heading
                const Text(
                  'Student Registration Form',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F766E),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Fill out all required academic details below',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 16),

                // 2. TextField - Student Name
                TextField(
                  controller: _nameController,
                  textAlign: TextAlign.center,
                  decoration: const InputDecoration(
                    labelText: 'Enter Student Name',
                    hintText: 'e.g. Samiya',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),

                // 3. TextField - Registration Number
                TextField(
                  controller: _regController,
                  textAlign: TextAlign.center,
                  decoration: const InputDecoration(
                    labelText: 'Enter Registration Number',
                    hintText: 'e.g. FA24-BCS-057',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 14),

                // 4. Radio Button - Gender (Male/Female)
                const Text(
                  'Select Gender',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Radio<String>(
                      value: 'Male',
                      groupValue: _selectedGender,
                      onChanged: (val) =>
                          setState(() => _selectedGender = val!),
                    ),
                    const Text('Male'),
                    const SizedBox(width: 18),
                    Radio<String>(
                      value: 'Female',
                      groupValue: _selectedGender,
                      onChanged: (val) =>
                          setState(() => _selectedGender = val!),
                    ),
                    const Text('Female'),
                  ],
                ),
                const Divider(height: 14),

                // 5. Checkbox - Hobbies (Reading/Sports)
                const Text(
                  'Select Hobbies',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Checkbox(
                      value: _hobbyReading,
                      onChanged: (val) =>
                          setState(() => _hobbyReading = val ?? false),
                    ),
                    const Text('Reading'),
                    const SizedBox(width: 18),
                    Checkbox(
                      value: _hobbySports,
                      onChanged: (val) =>
                          setState(() => _hobbySports = val ?? false),
                    ),
                    const Text('Sports'),
                  ],
                ),
                const Divider(height: 14),

                // 6. Option List - Display 2-3 options
                const Text(
                  'Option List: Study Session',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                const SizedBox(height: 6),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: _sessionOptions.map((option) {
                    return ChoiceChip(
                      label: Text(option, style: const TextStyle(fontSize: 12)),
                      selected: _selectedSession == option,
                      onSelected: (_) =>
                          setState(() => _selectedSession = option),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),

                // 7. Selection List - Display 2-3 selectable items
                const Text(
                  'Selection List: Enrolled Courses',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                const SizedBox(height: 6),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: _courseItems.map((item) {
                    final isSelected = _selectedCourses.contains(item);
                    return InkWell(
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            _selectedCourses.remove(item);
                          } else {
                            _selectedCourses.add(item);
                          }
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              isSelected
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                              size: 18,
                              color: isSelected
                                  ? const Color(0xFF0F766E)
                                  : Colors.grey,
                            ),
                            const SizedBox(width: 8),
                            Text(item, style: const TextStyle(fontSize: 13)),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const Divider(height: 18),

                // 8. Dropdown List - Select Department (CS/IT/SE/AI)
                const Text(
                  'Select Department',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                const SizedBox(height: 4),
                DropdownButton<String>(
                  value: _selectedDepartment,
                  alignment: Alignment.center,
                  items: _departments.map((dept) {
                    return DropdownMenuItem<String>(
                      value: dept,
                      alignment: Alignment.center,
                      child: Text('Department of $dept'),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedDepartment = val);
                    }
                  },
                ),
                const SizedBox(height: 14),

                // 9. Button & 10. Submit Button
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton(
                      onPressed: _resetAllFields,
                      child: const Text('Reset Form'),
                    ),
                    const SizedBox(width: 14),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F766E),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _buildSubmissionOutput,
                      child: const Text('Submit'),
                    ),
                  ],
                ),

                if (_submittedSummary != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFCCFBF1),
                      border: Border.all(color: const Color(0xFF14B8A6)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Text(
                          'Submitted Registration Output',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: Color(0xFF115E59),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _submittedSummary!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            color: Color(0xFF134E4A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
