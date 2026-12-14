
import 'package:flutter/material.dart';

class MilestonesPage extends StatefulWidget {
  const MilestonesPage({super.key});

  @override
  State<MilestonesPage> createState() => _MilestonesPageState();
}

class _MilestonesPageState extends State<MilestonesPage> {
  static const Color primary = Color(0xFF17365D);
  static const Color blue = Color(0xFF1769D2);
  static const Color background = Color(0xFFF5F9FE);
  static const Color border = Color(0xFFDCE6F2);
  static const Color muted = Color(0xFF647894);

  int selectedProject = 0;

  final List<Map<String, dynamic>> projects = [
    {
      'name': 'AI-Based Brain Tumour Classification',
      'milestones': [
        {'title': 'Project Idea and Problem Definition', 'description': 'Define the problem statement and project objectives.', 'done': true},
        {'title': 'Literature Survey', 'description': 'Research existing solutions and related studies.', 'done': true},
        {'title': 'Requirement Analysis', 'description': 'Identify functional and technical requirements.', 'done': false},
        {'title': 'Dataset Collection', 'description': 'Collect and prepare the required dataset.', 'done': false},
        {'title': 'Model Development', 'description': 'Develop and train the machine learning model.', 'done': false},
        {'title': 'Frontend and Backend Integration', 'description': 'Connect the application interface with backend APIs.', 'done': false},
        {'title': 'Testing and Deployment', 'description': 'Test the application and deploy the final project.', 'done': false},
      ],
    },
    {
      'name': 'AI Academic Project Mentor',
      'milestones': [
        {'title': 'Project Planning', 'description': 'Finalize the project idea and requirements.', 'done': true},
        {'title': 'UI/UX Development', 'description': 'Design and implement the Flutter frontend.', 'done': true},
        {'title': 'Backend API Development', 'description': 'Develop FastAPI endpoints.', 'done': false},
        {'title': 'Database Integration', 'description': 'Connect the application with MySQL.', 'done': false},
        {'title': 'AI Integration', 'description': 'Integrate AI-powered project guidance.', 'done': false},
        {'title': 'Testing and Deployment', 'description': 'Test and deploy the application.', 'done': false},
      ],
    },
  ];

  List<Map<String, dynamic>> get milestones =>
      projects[selectedProject]['milestones'] as List<Map<String, dynamic>>;

  int get completedCount =>
      milestones.where((m) => m['done'] == true).length;

  double get progress =>
      milestones.isEmpty ? 0 : completedCount / milestones.length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: primary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Project Milestones',
          style: TextStyle(
            color: primary,
            fontWeight: FontWeight.bold,
            fontSize: 21,
          ),
        ),
      ),
      body: Material(
        color: background,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Track your project journey and achieve your goals step by step.',
                  style: TextStyle(color: muted, fontSize: 14),
                ),
                const SizedBox(height: 24),

                // Project selection
                _sectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Select Project',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: primary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<int>(
                        initialValue: selectedProject,
                        isExpanded: true,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: background,
                          prefixIcon: const Icon(
                            Icons.folder_open,
                            color: blue,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: border),
                          ),
                        ),
                        items: List.generate(
                          projects.length,
                          (index) => DropdownMenuItem<int>(
                            value: index,
                            child: Text(
                              projects[index]['name'] as String,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              selectedProject = value;
                            });
                          }
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Progress overview
                _sectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.trending_up, color: blue, size: 23),
                          SizedBox(width: 10),
                          Text(
                            'Overall Progress',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Project Completion',
                            style: TextStyle(color: muted),
                          ),
                          Text(
                            '${(progress * 100).round()}%',
                            style: const TextStyle(
                              color: blue,
                              fontWeight: FontWeight.bold,
                              fontSize: 22,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 12,
                          backgroundColor: const Color(0xFFE5F2FF),
                          valueColor:
                              const AlwaysStoppedAnimation<Color>(blue),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          _statBox(
                            'Total',
                            '${milestones.length}',
                            Icons.flag,
                            blue,
                          ),
                          const SizedBox(width: 10),
                          _statBox(
                            'Completed',
                            '$completedCount',
                            Icons.check_circle,
                            Colors.green,
                          ),
                          const SizedBox(width: 10),
                          _statBox(
                            'Pending',
                            '${milestones.length - completedCount}',
                            Icons.pending_actions,
                            Colors.orange,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Milestone heading
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Your Milestones',
                      style: TextStyle(
                        color: primary,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '$completedCount/${milestones.length} completed',
                      style: const TextStyle(
                        color: muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Milestone list
                ...List.generate(milestones.length, (index) {
                  final milestone = milestones[index];
                  final isDone = milestone['done'] == true;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: border),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Checkbox(
                            value: isDone,
                            activeColor: Colors.green,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                            onChanged: (value) {
                              setState(() {
                                milestone['done'] = value ?? false;
                              });
                            },
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  milestone['title'] as String,
                                  style: TextStyle(
                                    color: primary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    decoration: isDone
                                        ? TextDecoration.lineThrough
                                        : TextDecoration.none,
                                  ),
                                ),
                                const SizedBox(height: 7),
                                Text(
                                  milestone['description'] as String,
                                  style: const TextStyle(
                                    color: muted,
                                    fontSize: 13,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isDone
                                        ? const Color(0xFFE6F6ED)
                                        : const Color(0xFFFFF3DF),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    isDone ? 'Completed' : 'Pending',
                                    style: TextStyle(
                                      color: isDone
                                          ? Colors.green.shade700
                                          : Colors.orange.shade800,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),

                const SizedBox(height: 12),

                // Completion message
                if (completedCount == milestones.length)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE6F6ED),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Column(
                      children: [
                        Icon(Icons.celebration,
                            color: Colors.green, size: 35),
                        SizedBox(height: 8),
                        Text(
                          'Congratulations!',
                          style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        Text(
                          'You have completed all project milestones.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: primary),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: child,
    );
  }

  Widget _statBox(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 21),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                color: muted,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
