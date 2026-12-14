
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

class CreateProjectPage extends StatefulWidget {
  const CreateProjectPage({super.key});

  @override
  State<CreateProjectPage> createState() => _CreateProjectPageState();
}

class _CreateProjectPageState extends State<CreateProjectPage> {
  // Project theme
  static const Color navy = Color(0xFF17365D);
  static const Color primary = Color(0xFF3730A3);
  static const Color blue = Color(0xFF1769D2);
  static const Color cyan = Color(0xFF06B6D4);
  static const Color background = Color(0xFFF5F9FE);
  static const Color paleBlue = Color(0xFFE5F2FF);
  static const Color textColor = Color(0xFF202B40);
  static const Color muted = Color(0xFF647894);
  static const Color borderColor = Color(0xFFDCE6F2);

  // Keep your existing backend endpoint.
  static const String apiUrl =
      'http://127.0.0.1:8000/api/projects/blueprint';

  final _formKey = GlobalKey<FormState>();

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _ideaController = TextEditingController();
  final TextEditingController _problemController = TextEditingController();
  final TextEditingController _technologyController =
      TextEditingController();
  final TextEditingController _skillsController = TextEditingController();

  int _currentStep = 0;
  bool _isLoading = false;

  String _category = 'Artificial Intelligence';
  String _difficulty = 'Intermediate';
  String _duration = '8 Weeks';

  final List<String> _availableTechnologies = [
    'Python',
    'Flutter',
    'Dart',
    'React',
    'Java',
    'MySQL',
    'FastAPI',
    'Firebase',
    'TensorFlow',
    'Machine Learning',
    'OpenCV',
    'MongoDB',
    'HTML/CSS',
    'JavaScript',
  ];

  final Set<String> _selectedTechnologies = {};

  Map<String, dynamic>? _blueprint;

  final List<String> _categories = [
    'Artificial Intelligence',
    'Machine Learning',
    'Web Development',
    'Mobile Application',
    'Healthcare',
    'Data Science',
    'Cybersecurity',
    'Blockchain',
    'IoT',
    'Other',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _ideaController.dispose();
    _problemController.dispose();
    _technologyController.dispose();
    _skillsController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------
  // FORM VALIDATION AND NAVIGATION
  // ---------------------------------------------------------

  bool _validateCurrentStep() {
    if (_currentStep == 0) {
      if (_titleController.text.trim().isEmpty ||
          _ideaController.text.trim().isEmpty) {
        _showMessage('Please enter your project title and idea.');
        return false;
      }
    }

    if (_currentStep == 1) {
      if (_problemController.text.trim().isEmpty) {
        _showMessage('Please describe the problem your project solves.');
        return false;
      }
    }

    return true;
  }

  void _nextStep() {
    if (!_validateCurrentStep()) return;

    if (_currentStep < 2) {
      setState(() {
        _currentStep++;
      });
    } else {
      _generateBlueprint();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
      });
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: navy,
      ),
    );
  }

  // ---------------------------------------------------------
  // BACKEND API INTEGRATION
  // ---------------------------------------------------------

  Future<void> _generateBlueprint() async {
    if (!_validateCurrentStep()) return;

    final technologies = [
      ..._selectedTechnologies,
      if (_technologyController.text.trim().isNotEmpty)
        _technologyController.text.trim(),
    ];

    setState(() {
      _isLoading = true;
      _blueprint = null;
    });

    try {
      final response = await http
          .post(
            Uri.parse(apiUrl),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'title': _titleController.text.trim(),
              'idea': _ideaController.text.trim(),
              'problem': _problemController.text.trim(),
              'category': _category,
              'technology': technologies.join(', '),
              'difficulty': _difficulty,
              'duration': _duration,
              'skills': _skillsController.text.trim(),
            }),
          )
          .timeout(const Duration(seconds: 90));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);

        if (decoded is! Map) {
          throw Exception('Invalid blueprint response from backend.');
        }

        final responseMap = Map<String, dynamic>.from(decoded);

        final blueprintData = responseMap['blueprint'] is Map
            ? Map<String, dynamic>.from(responseMap['blueprint'])
            : responseMap;

        if (!mounted) return;

        setState(() {
          _blueprint = blueprintData;
        });

        _showMessage('Your AI project blueprint is ready!');
      } else {
        String errorMessage = 'Server error: ${response.statusCode}';

        try {
          final errorData = jsonDecode(response.body);
          if (errorData is Map) {
            errorMessage = errorData['detail']?.toString() ??
                errorData['message']?.toString() ??
                errorMessage;
          }
        } catch (_) {}

        throw Exception(errorMessage);
      }
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Could not generate blueprint. ${e.toString().replaceFirst('Exception: ', '')}',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // ---------------------------------------------------------
  // GENERAL HELPERS
  // ---------------------------------------------------------

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    return {};
  }

  List<dynamic> _asList(dynamic value) {
    if (value is List) return value;
    if (value == null || value.toString().trim().isEmpty) return [];
    return [value];
  }

  String _read(Map<String, dynamic> data, List<String> keys,
      [String fallback = 'Not provided']) {
    for (final key in keys) {
      final value = data[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString();
      }
    }
    return fallback;
  }

  String _formatValue(dynamic value) {
    if (value == null) return 'Not provided';

    if (value is Map) {
      return value.entries
          .map((e) => '${e.key}: ${e.value}')
          .join('\n');
    }

    if (value is List) {
      return value.map((e) => _formatValue(e)).join('\n');
    }

    return value.toString();
  }

  // ---------------------------------------------------------
  // MAIN SCREEN
  // ---------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: _blueprint != null
                  ? _buildBlueprintResult()
                  : _buildCreationScreen(),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // HEADER
  // ---------------------------------------------------------

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 15,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: borderColor),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () {
              if (_blueprint != null) {
                setState(() {
                  _blueprint = null;
                });
              } else if (_currentStep > 0) {
                _previousStep();
              } else {
                Navigator.pop(context);
              }
            },
            icon: const Icon(Icons.arrow_back, color: navy),
          ),
          const SizedBox(width: 8),
          Container(
            height: 43,
            width: 43,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [primary, blue],
              ),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.school_rounded,
              color: Colors.white,
              size: 25,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ProjectMentor AI',
                  style: TextStyle(
                    color: navy,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Create your project',
                  style: TextStyle(
                    color: muted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.auto_awesome, color: blue),
          const SizedBox(width: 6),
          const Text(
            'AI Assistant',
            style: TextStyle(
              color: navy,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // PROJECT CREATION SCREEN
  // ---------------------------------------------------------

  Widget _buildCreationScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              _buildWelcomeSection(),
              const SizedBox(height: 25),
              _buildProgressIndicator(),
              const SizedBox(height: 25),
              _buildFormCard(),
              const SizedBox(height: 22),
              _buildTipCard(),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [navy, primary, blue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.auto_awesome, color: Colors.white, size: 15),
                SizedBox(width: 6),
                Text(
                  'AI POWERED PROJECT PLANNER',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 17),
          const Text(
            'Turn your idea into\nsomething amazing.',
            style: TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Tell us about your project. Let AI create a personalized roadmap to help you build it.',
            style: TextStyle(
              color: Colors.white.withOpacity(0.85),
              fontSize: 13,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 17),
          const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white, size: 17),
              SizedBox(width: 7),
              Text(
                'Smart project planning',
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
              SizedBox(width: 17),
              Icon(Icons.check_circle, color: Colors.white, size: 17),
              SizedBox(width: 7),
              Text(
                'Personalized roadmap',
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // PROGRESS INDICATOR
  // ---------------------------------------------------------

  Widget _buildProgressIndicator() {
    final titles = [
      'Project Basics',
      'Project Details',
      'Preferences',
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Text(
                'Your progress',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: navy,
                  fontSize: 14,
                ),
              ),
              const Spacer(),
              Text(
                'Step ${_currentStep + 1} of 3',
                style: const TextStyle(
                  color: blue,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            children: List.generate(3, (index) {
              final completed = index <= _currentStep;

              return Expanded(
                child: Container(
                  height: 6,
                  margin: const EdgeInsets.only(right: 5),
                  decoration: BoxDecoration(
                    color: completed ? blue : paleBlue,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 15),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(3, (index) {
              return Expanded(
                child: Column(
                  children: [
                    Icon(
                      index == 0
                          ? Icons.lightbulb_outline
                          : index == 1
                              ? Icons.description_outlined
                              : Icons.tune,
                      size: 21,
                      color: index <= _currentStep ? blue : muted,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      titles[index],
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: index == _currentStep
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: index <= _currentStep ? navy : muted,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // FORM CARD
  // ---------------------------------------------------------

  Widget _buildFormCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: navy.withOpacity(0.035),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStepTitle(),
            const SizedBox(height: 22),
            if (_currentStep == 0) _buildBasicDetails(),
            if (_currentStep == 1) _buildProjectDetails(),
            if (_currentStep == 2) _buildPreferences(),
            const SizedBox(height: 28),
            Row(
              children: [
                if (_currentStep > 0)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _previousStep,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: navy,
                        side: const BorderSide(color: borderColor),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      child: const Text('Back'),
                    ),
                  ),
                if (_currentStep > 0) const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _nextStep,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: navy,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: muted,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                      elevation: 0,
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _currentStep == 2
                                    ? Icons.auto_awesome
                                    : Icons.arrow_forward,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _currentStep == 2
                                    ? 'Generate AI Blueprint'
                                    : 'Continue',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepTitle() {
    final titles = [
      'Tell us about your idea',
      'Define your project',
      'Customize your roadmap',
    ];

    final subtitles = [
      'Start with the basic information about your project.',
      'Explain the problem and your proposed solution.',
      'Choose your preferred technologies and project level.',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titles[_currentStep],
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
            color: navy,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          subtitles[_currentStep],
          style: const TextStyle(
            fontSize: 13,
            color: muted,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------
  // STEP 1: BASIC DETAILS
  // ---------------------------------------------------------

  Widget _buildBasicDetails() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel('Project Title', required: true),
        _textField(
          controller: _titleController,
          hint: 'e.g. AI-Based Brain Tumour Classification',
          icon: Icons.title,
        ),
        const SizedBox(height: 21),
        _fieldLabel('Project Category'),
        DropdownButtonFormField<String>(
          value: _category,
          isExpanded: true,
          decoration: _inputDecoration(
            hint: 'Select project category',
            icon: Icons.category_outlined,
          ),
          items: _categories.map((category) {
            return DropdownMenuItem(
              value: category,
              child: Text(
                category,
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() => _category = value);
            }
          },
        ),
        const SizedBox(height: 21),
        _fieldLabel('Describe Your Project Idea', required: true),
        _textField(
          controller: _ideaController,
          hint:
              'Explain what you want to build and how it will work...',
          icon: Icons.lightbulb_outline,
          maxLines: 5,
        ),
        const SizedBox(height: 10),
        _buildHelperText(
          'Tip: Explain the main purpose and what makes your idea useful.',
        ),
      ],
    );
  }

  // ---------------------------------------------------------
  // STEP 2: PROJECT DETAILS
  // ---------------------------------------------------------

  Widget _buildProjectDetails() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel('Problem Statement', required: true),
        _textField(
          controller: _problemController,
          hint:
              'What real-world problem does your project solve?',
          icon: Icons.report_problem_outlined,
          maxLines: 5,
        ),
        const SizedBox(height: 10),
        _buildHelperText(
          'Example: Early detection of diseases is difficult due to limited access to specialists.',
        ),
        const SizedBox(height: 24),
        _fieldLabel('Additional Skills (Optional)'),
        _textField(
          controller: _skillsController,
          hint: 'e.g. Python, Data Analysis, UI Design',
          icon: Icons.psychology_outlined,
        ),
        const SizedBox(height: 10),
        _buildHelperText(
          'Mention skills your team already knows.',
        ),
      ],
    );
  }

  // ---------------------------------------------------------
  // STEP 3: PREFERENCES
  // ---------------------------------------------------------

  Widget _buildPreferences() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel('Difficulty Level'),
        DropdownButtonFormField<String>(
          value: _difficulty,
          decoration: _inputDecoration(
            hint: 'Choose difficulty',
            icon: Icons.signal_cellular_alt,
          ),
          items: ['Beginner', 'Intermediate', 'Advanced'].map((value) {
            return DropdownMenuItem(
              value: value,
              child: Text(value),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() => _difficulty = value);
            }
          },
        ),
        const SizedBox(height: 22),
        _fieldLabel('Expected Project Duration'),
        DropdownButtonFormField<String>(
          value: _duration,
          decoration: _inputDecoration(
            hint: 'Choose duration',
            icon: Icons.calendar_month_outlined,
          ),
          items: [
            '2 Weeks',
            '4 Weeks',
            '6 Weeks',
            '8 Weeks',
            '12 Weeks',
            '16 Weeks',
          ].map((value) {
            return DropdownMenuItem(
              value: value,
              child: Text(value),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() => _duration = value);
            }
          },
        ),
        const SizedBox(height: 24),
        _fieldLabel('Select Preferred Technologies'),
        const Text(
          'Choose the technologies you want to use. You can select multiple.',
          style: TextStyle(
            color: muted,
            fontSize: 12,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 13),
        Wrap(
          spacing: 9,
          runSpacing: 10,
          children: _availableTechnologies.map((technology) {
            final selected = _selectedTechnologies.contains(technology);

            return FilterChip(
              label: Text(technology),
              selected: selected,
              showCheckmark: true,
              selectedColor: paleBlue,
              backgroundColor: Colors.white,
              checkmarkColor: blue,
              side: BorderSide(
                color: selected ? blue : borderColor,
              ),
              labelStyle: TextStyle(
                color: selected ? primary : textColor,
                fontWeight:
                    selected ? FontWeight.bold : FontWeight.normal,
                fontSize: 12,
              ),
              onSelected: (value) {
                setState(() {
                  if (value) {
                    _selectedTechnologies.add(technology);
                  } else {
                    _selectedTechnologies.remove(technology);
                  }
                });
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 18),
        _fieldLabel('Other Technologies (Optional)'),
        _textField(
          controller: _technologyController,
          hint: 'Add other technologies separated by commas',
          icon: Icons.add_circle_outline,
        ),
        const SizedBox(height: 18),
        _buildReviewCard(),
      ],
    );
  }

  Widget _buildReviewCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: paleBlue.withOpacity(0.55),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.fact_check_outlined, color: primary, size: 20),
              SizedBox(width: 8),
              Text(
                'Your Project Preferences',
                style: TextStyle(
                  color: navy,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _reviewRow('Category', _category),
          _reviewRow('Difficulty', _difficulty),
          _reviewRow('Duration', _duration),
          _reviewRow(
            'Technologies',
            _selectedTechnologies.isEmpty
                ? 'Not selected'
                : _selectedTechnologies.join(', '),
          ),
        ],
      ),
    );
  }

  Widget _reviewRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 95,
            child: Text(
              label,
              style: const TextStyle(
                color: muted,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: navy,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // COMMON FORM WIDGETS
  // ---------------------------------------------------------

  Widget _fieldLabel(String label, {bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: RichText(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            color: textColor,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          children: [
            if (required)
              const TextSpan(
                text: ' *',
                style: TextStyle(color: Colors.red),
              ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: muted,
        fontSize: 12,
      ),
      prefixIcon: Icon(icon, color: blue, size: 20),
      filled: true,
      fillColor: const Color(0xFFFAFCFF),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 16,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: blue, width: 1.5),
      ),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(
        color: textColor,
        fontSize: 13,
      ),
      decoration: _inputDecoration(
        hint: hint,
        icon: icon,
      ),
    );
  }

  Widget _buildHelperText(String message) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.info_outline,
          size: 15,
          color: blue,
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(
              color: muted,
              fontSize: 11,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTipCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF6FF),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: borderColor),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.tips_and_updates_outlined, color: blue, size: 23),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pro Tip',
                  style: TextStyle(
                    color: navy,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'The more details you provide, the more useful and personalized your AI-generated project blueprint will be.',
                  style: TextStyle(
                    color: muted,
                    fontSize: 12,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // BLUEPRINT RESULT SCREEN
  // ---------------------------------------------------------

  Widget _buildBlueprintResult() {
    final data = _blueprint ?? {};

    final visibility = _asMap(data['visibility_analysis']);
    final scope = _asMap(data['scope_definition']);
    final stack = _asMap(data['technical_stack']);
    final timeline = _asMap(data['timeline_plan']);

    final score = _read(
      visibility,
      ['feasibility_score'],
      '',
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildResultHero(),
              const SizedBox(height: 20),
              _buildProjectSummaryCard(),
              const SizedBox(height: 17),
              if (score.isNotEmpty) ...[
                _buildFeasibilityCard(visibility, score),
                const SizedBox(height: 17),
              ],
              _buildBlueprintSection(
                icon: Icons.analytics_outlined,
                title: 'Project Feasibility',
                subtitle: 'Understand your project potential',
                children: [
                  _detailItem(
                    'Difficulty',
                    _read(visibility, ['difficulty'], _difficulty),
                  ),
                  _detailItem(
                    'Summary',
                    _read(visibility, ['summary']),
                  ),
                  _dynamicList(
                    'Strengths',
                    visibility['strengths'],
                    Icons.check_circle_outline,
                  ),
                  _dynamicList(
                    'Potential Risks',
                    visibility['risks'],
                    Icons.warning_amber_rounded,
                  ),
                  _dynamicList(
                    'Recommendations',
                    visibility['recommendations'],
                    Icons.lightbulb_outline,
                  ),
                ],
              ),
              const SizedBox(height: 15),
              _buildBlueprintSection(
                icon: Icons.track_changes,
                title: 'Project Scope',
                subtitle: 'What you will build',
                children: [
                  _detailItem(
                    'Main Objective',
                    _read(scope, ['objective']),
                  ),
                  _dynamicList(
                    'Core Features',
                    scope['core_features'],
                    Icons.check_circle_outline,
                  ),
                  _dynamicList(
                    'Optional Features',
                    scope['optional_features'],
                    Icons.add_circle_outline,
                  ),
                  _dynamicList(
                    'Functional Requirements',
                    scope['functional_requirements'],
                    Icons.list_alt,
                  ),
                  _dynamicList(
                    'Expected Deliverables',
                    scope['deliverables'],
                    Icons.inventory_2_outlined,
                  ),
                ],
              ),
              const SizedBox(height: 15),
              _buildBlueprintSection(
                icon: Icons.code,
                title: 'Recommended Technology Stack',
                subtitle: 'Tools and technologies for your project',
                children: [
                  _technologyCard(
                    'Frontend',
                    stack['frontend'],
                    Icons.web,
                  ),
                  _technologyCard(
                    'Backend',
                    stack['backend'],
                    Icons.dns_outlined,
                  ),
                  _technologyCard(
                    'Database',
                    stack['database'],
                    Icons.storage,
                  ),
                  _technologyCard(
                    'AI / ML Tools',
                    stack['ai_tools'],
                    Icons.psychology_outlined,
                  ),
                  _technologyCard(
                    'Other Tools',
                    stack['other_tools'],
                    Icons.build_outlined,
                  ),
                  _dynamicList(
                    'Additional Recommendations',
                    stack['recommendations'],
                    Icons.tips_and_updates_outlined,
                  ),
                ],
              ),
              const SizedBox(height: 15),
              _buildBlueprintSection(
                icon: Icons.timeline,
                title: 'Development Roadmap',
                subtitle: 'Your project development journey',
                children: [
                  _buildMilestones(timeline['milestones']),
                  _dynamicList(
                    'Testing Plan',
                    timeline['testing_plan'],
                    Icons.verified_outlined,
                  ),
                  _dynamicList(
                    'Documentation Tasks',
                    timeline['documentation_tasks'],
                    Icons.description_outlined,
                  ),
                  _detailItem(
                    'Final Review',
                    _read(timeline, ['final_review']),
                  ),
                ],
              ),
              const SizedBox(height: 23),
              _buildResultActions(),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultHero() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(23),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [navy, primary, blue],
        ),
        borderRadius: BorderRadius.circular(19),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.16),
              borderRadius: BorderRadius.circular(25),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.auto_awesome, color: Colors.white, size: 15),
                SizedBox(width: 7),
                Text(
                  'AI GENERATED BLUEPRINT',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 17),
          const Text(
            'Your project blueprint is ready!',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            'Your personalized project plan is organized below. Explore each section to start building.',
            style: TextStyle(
              color: Colors.white.withOpacity(0.85),
              fontSize: 12,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProjectSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'YOUR PROJECT',
            style: TextStyle(
              color: muted,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            _titleController.text.trim(),
            style: const TextStyle(
              color: navy,
              fontWeight: FontWeight.bold,
              fontSize: 21,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _infoTag(_category, Icons.category_outlined),
              _infoTag(_difficulty, Icons.signal_cellular_alt),
              _infoTag(_duration, Icons.calendar_month_outlined),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoTag(String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: paleBlue,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: navy,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeasibilityCard(
    Map<String, dynamic> visibility,
    String score,
  ) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Container(
            height: 55,
            width: 55,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F7EF),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.assessment_outlined,
              color: Color(0xFF15945B),
              size: 28,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Feasibility Assessment',
                  style: TextStyle(
                    color: navy,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _read(visibility, ['summary'], 'AI assessment'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: muted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            score,
            style: const TextStyle(
              color: Color(0xFF15945B),
              fontWeight: FontWeight.bold,
              fontSize: 19,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // BLUEPRINT SECTION CARDS
  // ---------------------------------------------------------

  Widget _buildBlueprintSection({
    required IconData icon,
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
        ),
        child: ExpansionTile(
          initiallyExpanded: true,
          tilePadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 8,
          ),
          childrenPadding: const EdgeInsets.fromLTRB(
            18,
            0,
            18,
            18,
          ),
          leading: Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: paleBlue,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: primary, size: 22),
          ),
          title: Text(
            title,
            style: const TextStyle(
              color: navy,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              subtitle,
              style: const TextStyle(
                color: muted,
                fontSize: 11,
              ),
            ),
          ),
          children: children,
        ),
      ),
    );
  }

  Widget _detailItem(String title, String value) {
    if (value == 'Not provided' || value.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: primary,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: textColor,
              fontSize: 12,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _dynamicList(
    String title,
    dynamic values,
    IconData icon,
  ) {
    final items = _asList(values);

    if (items.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: primary,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 9),
          ...items.map((item) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: blue, size: 16),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      _formatValue(item),
                      style: const TextStyle(
                        color: textColor,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _technologyCard(
    String title,
    dynamic value,
    IconData icon,
  ) {
    if (value == null ||
        value.toString().trim().isEmpty ||
        (value is List && value.isEmpty)) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFCFF),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: blue, size: 21),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: navy,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _formatValue(value),
                  style: const TextStyle(
                    color: muted,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // DEVELOPMENT MILESTONES
  // ---------------------------------------------------------

  Widget _buildMilestones(dynamic milestones) {
    final items = _asList(milestones);

    if (items.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Development Milestones',
            style: TextStyle(
              color: primary,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 15),
          ...List.generate(items.length, (index) {
            final item = items[index];
            final milestone = _asMap(item);

            final title = _read(
              milestone,
              ['title', 'name', 'milestone'],
              'Milestone ${index + 1}',
            );

            final description = _read(
              milestone,
              ['description', 'details', 'tasks'],
              '',
            );

            final duration = _read(
              milestone,
              ['duration', 'week', 'timeline'],
              '',
            );

            return Padding(
              padding: const EdgeInsets.only(bottom: 15),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Container(
                        height: 31,
                        width: 31,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: primary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${index + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      if (index != items.length - 1)
                        Container(
                          height: 45,
                          width: 2,
                          color: borderColor,
                        ),
                    ],
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAFCFF),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: borderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              color: navy,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          if (duration.isNotEmpty) ...[
                            const SizedBox(height: 5),
                            Text(
                              duration,
                              style: const TextStyle(
                                color: blue,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          if (description.isNotEmpty) ...[
                            const SizedBox(height: 7),
                            Text(
                              description,
                              style: const TextStyle(
                                color: muted,
                                fontSize: 12,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // BLUEPRINT ACTIONS
  // ---------------------------------------------------------

  Widget _buildResultActions() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () {
              Clipboard.setData(
                ClipboardData(
                  text: const JsonEncoder.withIndent('  ')
                      .convert(_blueprint),
                ),
              );
              _showMessage('Blueprint JSON copied successfully!');
            },
            icon: const Icon(Icons.copy_outlined),
            label: const Text('Copy Complete Blueprint'),
            style: ElevatedButton.styleFrom(
              backgroundColor: navy,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _isLoading ? null : _generateBlueprint,
            icon: const Icon(Icons.refresh),
            label: const Text('Regenerate Blueprint'),
            style: OutlinedButton.styleFrom(
              foregroundColor: primary,
              side: const BorderSide(color: primary),
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: () {
            setState(() {
              _blueprint = null;
              _currentStep = 0;
            });
          },
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Edit Project Details'),
          style: TextButton.styleFrom(
            foregroundColor: muted,
          ),
        ),
      ],
    );
  }
}
