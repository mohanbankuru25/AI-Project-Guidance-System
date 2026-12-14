
import 'package:flutter/material.dart';
import 'project_page.dart';

class MyProjectsPage extends StatefulWidget {
  const MyProjectsPage({super.key});

  @override
  State<MyProjectsPage> createState() => _MyProjectsPageState();
}

class _MyProjectsPageState extends State<MyProjectsPage> {
  final TextEditingController _searchController =
      TextEditingController();

  String selectedFilter = 'All';

  final List<Map<String, dynamic>> projects = [
    {
      'title': 'AI Academic Project Mentor',
      'description':
          'An AI-powered platform for project planning and student guidance.',
      'category': 'Artificial Intelligence',
      'progress': 0.65,
      'status': 'In Progress',
      'icon': Icons.psychology_rounded,
      'color': const Color(0xFF2563EB),
      'nextMilestone': 'Complete API integration',
      'deadline': '20 Nov 2026',
    },
    {
      'title': 'Healthcare Data Analysis',
      'description':
          'Analyze healthcare datasets using machine learning techniques.',
      'category': 'Healthcare',
      'progress': 0.35,
      'status': 'In Progress',
      'icon': Icons.health_and_safety_rounded,
      'color': const Color(0xFF0D9488),
      'nextMilestone': 'Prepare the dataset',
      'deadline': '23 Nov 2026',
    },
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get filteredProjects {
    return projects.where((project) {
      final matchesSearch = project['title']
          .toString()
          .toLowerCase()
          .contains(_searchController.text.toLowerCase());

      final matchesFilter = selectedFilter == 'All' ||
          project['status'] == selectedFilter;

      return matchesSearch && matchesFilter;
    }).toList();
  }

  int get completedCount => projects
      .where((p) => p['status'] == 'Completed')
      .length;

  int get activeCount => projects
      .where((p) => p['status'] == 'In Progress')
      .length;

  void openProjectDetails(Map<String, dynamic> project) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(25),
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    height: 5,
                    width: 45,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCE6F2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 25,
                      backgroundColor:
                          (project['color'] as Color).withOpacity(0.12),
                      child: Icon(
                        project['icon'] as IconData,
                        color: project['color'] as Color,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        project['title'].toString(),
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF17365D),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  project['description'].toString(),
                  style: const TextStyle(
                    color: Color(0xFF647894),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Project Progress',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: project['progress'] as double,
                  minHeight: 9,
                  backgroundColor: const Color(0xFFE5EDF7),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    project['color'] as Color,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                const SizedBox(height: 8),
                Text(
                  '${((project['progress'] as double) * 100).round()}% completed',
                  style: const TextStyle(
                    color: Color(0xFF647894),
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Next Milestone',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F6FC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    project['nextMilestone'].toString(),
                    style: const TextStyle(
                      color: Color(0xFF17365D),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Target date: ${project['deadline']}',
                  style: const TextStyle(
                    color: Color(0xFF647894),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF17365D),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Close Details'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFDCE6F2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 23),
            const SizedBox(height: 14),
            Text(
              value,
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: Color(0xFF17365D),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF647894),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildProjectCard(Map<String, dynamic> project) {
    final progress = project['progress'] as double;
    final color = project['color'] as Color;

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDCE6F2)),
        boxShadow: [
          BoxShadow(
            color: Colors.blueGrey.withOpacity(0.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  project['icon'] as IconData,
                  color: color,
                  size: 25,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: project['status'] == 'Completed'
                      ? const Color(0xFFE0F5ED)
                      : const Color(0xFFE5F1FF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  project['status'].toString(),
                  style: TextStyle(
                    color: project['status'] == 'Completed'
                        ? const Color(0xFF0D9488)
                        : const Color(0xFF1769D2),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          Text(
            project['title'].toString(),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF17365D),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            project['description'].toString(),
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF647894),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 13),
          Text(
            project['category'].toString(),
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Overall Progress',
                style: TextStyle(
                  color: Color(0xFF647894),
                  fontSize: 12,
                ),
              ),
              Text(
                '${(progress * 100).round()}%',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: const Color(0xFFEAF0F7),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 17),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F7FC),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.flag_outlined,
                  color: Color(0xFF4338CA),
                  size: 19,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Next milestone',
                        style: TextStyle(
                          color: Color(0xFF647894),
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        project['nextMilestone'].toString(),
                        style: const TextStyle(
                          color: Color(0xFF17365D),
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => openProjectDetails(project),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF3730A3),
                side: const BorderSide(
                  color: Color(0xFFDCE6F2),
                ),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('View Project Details'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FE),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: const Color(0xFF17365D),
        title: const Text(
          'My Projects',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(23),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFE4F0FF),
                    Color(0xFFF1F6FF),
                  ],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFD5E6FF)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'YOUR WORKSPACE',
                    style: TextStyle(
                      color: Color(0xFF3730A3),
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'All your ideas, in one place.',
                    style: TextStyle(
                      color: Color(0xFF17365D),
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Manage your projects, monitor progress and '
                    'keep moving towards your goals.',
                    style: TextStyle(
                      color: Color(0xFF647894),
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const CreateProjectPage(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add, size: 19),
                    label: const Text('Create New Project'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF17365D),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 13,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                buildStatCard(
                  'Total Projects',
                  '${projects.length}',
                  Icons.folder_open_rounded,
                  const Color(0xFF2563EB),
                ),
                const SizedBox(width: 12),
                buildStatCard(
                  'In Progress',
                  '$activeCount',
                  Icons.autorenew_rounded,
                  const Color(0xFF0D9488),
                ),
                const SizedBox(width: 12),
                buildStatCard(
                  'Completed',
                  '$completedCount',
                  Icons.task_alt_rounded,
                  const Color(0xFF7C3AED),
                ),
              ],
            ),
            const SizedBox(height: 28),
            const Text(
              'Your Projects',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: Color(0xFF17365D),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Search and manage your academic projects.',
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF647894),
              ),
            ),
            const SizedBox(height: 17),
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search your projects...',
                prefixIcon: const Icon(
                  Icons.search,
                  color: Color(0xFF647894),
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close),
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFFDCE6F2),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFFDCE6F2),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFF3730A3),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 15),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['All', 'In Progress', 'Completed', 'On Hold']
                    .map((filter) {
                  final isSelected = selectedFilter == filter;

                  return Padding(
                    padding: const EdgeInsets.only(right: 9),
                    child: ChoiceChip(
                      label: Text(filter),
                      selected: isSelected,
                      onSelected: (_) {
                        setState(() {
                          selectedFilter = filter;
                        });
                      },
                      selectedColor: const Color(0xFF3730A3),
                      backgroundColor: Colors.white,
                      labelStyle: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : const Color(0xFF647894),
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                      side: const BorderSide(
                        color: Color(0xFFDCE6F2),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 19),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Project List',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Color(0xFF17365D),
                  ),
                ),
                Text(
                  '${filteredProjects.length} projects',
                  style: const TextStyle(
                    color: Color(0xFF647894),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (filteredProjects.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFFDCE6F2),
                  ),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.folder_off_outlined,
                      size: 45,
                      color: Color(0xFF94A3B8),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'No projects found',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF17365D),
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Try another search or change the filter.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF647894),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              )
            else
              ...filteredProjects.map(buildProjectCard),
            const SizedBox(height: 25),
          ],
        ),
      ),
    );
  }
}
