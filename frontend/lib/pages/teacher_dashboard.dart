import 'teacher_students_page.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class TeacherDashboard extends StatefulWidget {
  const TeacherDashboard({super.key});

  @override
  State<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends State<TeacherDashboard> {
  int selectedIndex = 0;

  final List<Map<String, dynamic>> students = [
    {
      'name': 'Aarav Sharma',
      'initials': 'AS',
      'project': 'AI Academic Project Mentor',
      'progress': 0.78,
      'status': 'On Track',
      'color': Color(0xFF0D9488),
    },
    {
      'name': 'Priya Patil',
      'initials': 'PP',
      'project': 'Healthcare Data Analysis',
      'progress': 0.42,
      'status': 'Needs Attention',
      'color': Color(0xFFD97706),
    },
    {
      'name': 'Rohan Deshmukh',
      'initials': 'RD',
      'project': 'Smart Campus Assistant',
      'progress': 0.65,
      'status': 'On Track',
      'color': Color(0xFF0D9488),
    },
    {
      'name': 'Sneha Kulkarni',
      'initials': 'SK',
      'project': 'Fake News Detection',
      'progress': 0.28,
      'status': 'At Risk',
      'color': Color(0xFFDC2626),
    },
    {
      'name': 'Aditya Joshi',
      'initials': 'AJ',
      'project': 'Student Performance Prediction',
      'progress': 0.91,
      'status': 'On Track',
      'color': Color(0xFF0D9488),
    },
  ];

  final List<Map<String, dynamic>> reviews = [
    {
      'student': 'Priya Patil',
      'project': 'Healthcare Data Analysis',
      'task': 'Dataset preparation',
      'date': '15 Oct 2026',
      'priority': 'High',
    },
    {
      'student': 'Sneha Kulkarni',
      'project': 'Fake News Detection',
      'task': 'Model evaluation',
      'date': '16 Oct 2026',
      'priority': 'High',
    },
    {
      'student': 'Rohan Deshmukh',
      'project': 'Smart Campus Assistant',
      'task': 'Architecture review',
      'date': '18 Oct 2026',
      'priority': 'Medium',
    },
  ];

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> selectPage(int index) async {
  if (index == 0) {
    setState(() => selectedIndex = 0);
    return;
  }

  if (index == 1) {
    setState(() => selectedIndex = 1);

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TeacherStudentsPage(
          students: students,
        ),
      ),
    );

    if (mounted) {
      setState(() => selectedIndex = 0);
    }

    return;
  }

  final labels = [
    'Overview',
    'Students',
    'Projects',
    'Reviews',
    'Reports',
    'My Profile',
  ];

  setState(() => selectedIndex = index);
  showMessage('${labels[index]} section will be connected next.');
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: MediaQuery.of(context).size.width < 850
          ? Drawer(child: _buildSidebar())
          : null,
      body: Row(
        children: [
          if (MediaQuery.of(context).size.width >= 850)
            SizedBox(width: 250, child: _buildSidebar()),
          Expanded(
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1400),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildWelcome(),
                            const SizedBox(height: 24),
                            _buildStats(),
                            const SizedBox(height: 30),
                            _buildSectionHeader(
                              'Student Progress',
                              'Monitor your students and their projects',
                              'View All',
                              () => selectPage(1),
                            ),
                            const SizedBox(height: 16),
                            _buildStudentTable(),
                            const SizedBox(height: 28),
                            _buildBottomSections(),
                            const SizedBox(height: 24),
                            _buildFooter(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar() {
    return Container(
      color: Colors.white,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 12, 32),
              child: Row(
                children: [
                  Container(
                    width: 43,
                    height: 43,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF3730A3),
                          Color(0xFF2563EB),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.school_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ProjectMentor AI',
                          style: TextStyle(
                            color: AppColors.navy,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Faculty workspace',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 22),
              child: Text(
                'FACULTY MENU',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                ),
              ),
            ),
            const SizedBox(height: 12),
            _buildNavItem(Icons.dashboard_rounded, 'Overview', 0),
            _buildNavItem(Icons.groups_rounded, 'Students', 1),
            _buildNavItem(Icons.folder_copy_rounded, 'Projects', 2),
            _buildNavItem(Icons.rate_review_outlined, 'Reviews', 3),
            _buildNavItem(Icons.bar_chart_rounded, 'Reports', 4),
            _buildNavItem(Icons.person_outline_rounded, 'My Profile', 5),
            const Spacer(),
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.paleBlue,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.auto_awesome_rounded,
                    color: AppColors.primary,
                    size: 27,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'AI Project Insights',
                    style: TextStyle(
                      color: AppColors.navy,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Identify delayed projects and students who need guidance.',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    final selected = selectedIndex == index;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () {
          selectPage(index);
          if (MediaQuery.of(context).size.width < 850) {
            Navigator.of(context).pop();
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 13,
          ),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primaryLight
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 21,
                color: selected
                    ? AppColors.primary
                    : AppColors.muted,
              ),
              const SizedBox(width: 13),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  color: selected
                      ? AppColors.primary
                      : AppColors.text,
                  fontWeight: selected
                      ? FontWeight.w600
                      : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      child: Row(
        children: [
          if (MediaQuery.of(context).size.width < 850)
            Builder(
              builder: (context) => IconButton(
                onPressed: () => Scaffold.of(context).openDrawer(),
                icon: const Icon(Icons.menu_rounded),
              ),
            ),
          const Expanded(
            child: Text(
              'Faculty Dashboard',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.navy,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => showMessage(
              'You have project reviews awaiting attention.',
            ),
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(width: 10),
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(50),
            ),
            child: const Icon(
              Icons.person_rounded,
              color: AppColors.primary,
            ),
          ),
          if (MediaQuery.of(context).size.width >= 500) ...[
            const SizedBox(width: 10),
            const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Faculty Member',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                ),
                Text(
                  'Faculty account',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildWelcome() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFE5F2FF),
            Color(0xFFF1F6FF),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFD8E8FC)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 550;

          final message = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'FACULTY WORKSPACE',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Welcome back, Faculty!',
                style: TextStyle(
                  color: AppColors.navy,
                  fontWeight: FontWeight.bold,
                  fontSize: 27,
                ),
              ),
              const SizedBox(height: 9),
              const Text(
                'Track student progress, review project milestones, and provide timely guidance to help every project succeed.',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 14,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: () => selectPage(1),
                icon: const Icon(Icons.groups_rounded),
                label: const Text('View Students'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.navy,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 15,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          );

          final illustration = Container(
            height: 115,
            width: compact ? double.infinity : 150,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.cast_for_education_rounded,
              color: AppColors.blue,
              size: 65,
            ),
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                message,
                const SizedBox(height: 20),
                illustration,
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: message),
              const SizedBox(width: 24),
              illustration,
            ],
          );
        },
      ),
    );
  }

  Widget _buildStats() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 900 ? 4 : (width >= 520 ? 2 : 1);
        final cardWidth = (width - (columns - 1) * 16) / columns;

        final stats = [
          {
            'title': 'Total Students',
            'value': '42',
            'subtitle': 'Students assigned',
            'icon': Icons.groups_rounded,
            'color': AppColors.blue,
            'bg': Color(0xFFE8F1FF),
          },
          {
            'title': 'Active Projects',
            'value': '28',
            'subtitle': 'Currently in progress',
            'icon': Icons.folder_copy_outlined,
            'color': AppColors.teal,
            'bg': Color(0xFFE2F7F3),
          },
          {
            'title': 'Pending Reviews',
            'value': '8',
            'subtitle': 'Awaiting your feedback',
            'icon': Icons.rate_review_outlined,
            'color': Color(0xFF7C3AED),
            'bg': Color(0xFFF1EAFE),
          },
          {
            'title': 'Need Attention',
            'value': '4',
            'subtitle': 'Projects flagged for review',
            'icon': Icons.warning_amber_rounded,
            'color': Color(0xFFD97706),
            'bg': Color(0xFFFFF3D6),
          },
        ];

        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: stats.map((stat) {
            return SizedBox(
              width: cardWidth,
              child: _buildStatCard(stat),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildStatCard(Map<String, dynamic> stat) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  stat['title'],
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: stat['bg'],
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  stat['icon'],
                  color: stat['color'],
                  size: 21,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Text(
            stat['value'],
            style: const TextStyle(
              color: AppColors.navy,
              fontSize: 29,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            stat['subtitle'],
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(
    String title,
    String subtitle,
    String action,
    VoidCallback onPressed,
  ) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.navy,
                  fontWeight: FontWeight.bold,
                  fontSize: 21,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: onPressed,
          child: Text(
            action,
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStudentTable() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(17),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 650;

          if (compact) {
            return Column(
              children: students.map((student) {
                return _buildStudentCompactCard(student);
              }).toList(),
            );
          }

          return Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 15,
                ),
                decoration: const BoxDecoration(
                  color: Color(0xFFF8FAFE),
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(17),
                  ),
                ),
                child: const Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text(
                        'STUDENT',
                        style: _headerStyle,
                      ),
                    ),
                    Expanded(
                      flex: 4,
                      child: Text(
                        'PROJECT',
                        style: _headerStyle,
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        'PROGRESS',
                        style: _headerStyle,
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        'STATUS',
                        style: _headerStyle,
                      ),
                    ),
                    SizedBox(width: 35),
                  ],
                ),
              ),
              ...students.map((student) => _buildStudentRow(student)),
            ],
          );
        },
      ),
    );
  }

  static const TextStyle _headerStyle = TextStyle(
    color: AppColors.muted,
    fontSize: 10,
    fontWeight: FontWeight.bold,
    letterSpacing: 0.6,
  );

  Widget _buildStudentRow(Map<String, dynamic> student) {
    final color = student['color'] as Color;
    final progress = student['progress'] as double;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 17),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.border),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Row(
              children: [
                _avatar(student['initials'], color),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    student['name'],
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 4,
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                student['project'],
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.only(right: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${(progress * 100).round()}%',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.navy,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 6,
                      backgroundColor: const Color(0xFFEDF1F7),
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: _statusBadge(student['status']),
          ),
          SizedBox(
            width: 35,
            child: IconButton(
              tooltip: 'View student',
              onPressed: () => _showStudentDetails(student),
              icon: const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentCompactCard(Map<String, dynamic> student) {
    final progress = student['progress'] as double;
    final color = student['color'] as Color;

    return InkWell(
      onTap: () => _showStudentDetails(student),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: AppColors.border),
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                _avatar(student['initials'], color),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        student['name'],
                        style: const TextStyle(
                          color: AppColors.navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        student['project'],
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                _statusBadge(student['status']),
              ],
            ),
            const SizedBox(height: 15),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Project progress',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                  ),
                ),
                Text(
                  '${(progress * 100).round()}%',
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 7,
                backgroundColor: const Color(0xFFEDF1F7),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _avatar(String initials, Color color) {
    return Container(
      height: 38,
      width: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(50),
      ),
      child: Text(
        initials,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _statusBadge(String status) {
    final Color color;
    final Color background;

    switch (status) {
      case 'On Track':
        color = const Color(0xFF0D9488);
        background = const Color(0xFFE2F7F3);
        break;
      case 'Needs Attention':
        color = const Color(0xFFD97706);
        background = const Color(0xFFFFF3D6);
        break;
      default:
        color = const Color(0xFFDC2626);
        background = const Color(0xFFFEE2E2);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  void _showStudentDetails(Map<String, dynamic> student) {
    showDialog(
      context: context,
      builder: (context) {
        final progress = student['progress'] as double;
        final color = student['color'] as Color;

        return AlertDialog(
          backgroundColor: Colors.white,
          title: const Text(
            'Student Project Details',
            style: TextStyle(color: AppColors.navy),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Student: ${student['name']}'),
              const SizedBox(height: 10),
              Text('Project: ${student['project']}'),
              const SizedBox(height: 10),
              Text('Progress: ${(progress * 100).round()}%'),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Text('Status: '),
                  _statusBadge(student['status']),
                ],
              ),
              const SizedBox(height: 15),
              LinearProgressIndicator(
                value: progress,
                color: color,
                backgroundColor: AppColors.border,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                showMessage('Feedback functionality will be added next.');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.navy,
                foregroundColor: Colors.white,
              ),
              child: const Text('Give Feedback'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBottomSections() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final reviewsCard = _buildReviews();
        final insightsCard = _buildInsights();

        if (constraints.maxWidth >= 800) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: reviewsCard),
              const SizedBox(width: 20),
              Expanded(flex: 2, child: insightsCard),
            ],
          );
        }

        return Column(
          children: [
            reviewsCard,
            const SizedBox(height: 20),
            insightsCard,
          ],
        );
      },
    );
  }

  Widget _buildReviews() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Pending Project Reviews',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Projects that may need your feedback.',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 18),
          ...reviews.map((review) {
            final high = review['priority'] == 'High';

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 40,
                    width: 40,
                    decoration: BoxDecoration(
                      color: high
                          ? const Color(0xFFFFF3D6)
                          : AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.rate_review_outlined,
                      color: high
                          ? const Color(0xFFD97706)
                          : AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          review['student'],
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: AppColors.navy,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${review['project']} • ${review['task']}',
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Due: ${review['date']}',
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 5),
                  TextButton(
                    onPressed: () => showMessage(
                      'Review details will be connected to the backend.',
                    ),
                    child: const Text('Review'),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildInsights() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'AI Project Insights',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Sample indicators from student projects.',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 20),
          _buildInsightRow(
            Icons.check_circle_outline_rounded,
            AppColors.teal,
            'On-track projects',
            'Most projects are progressing.',
          ),
          const SizedBox(height: 17),
          _buildInsightRow(
            Icons.warning_amber_rounded,
            const Color(0xFFD97706),
            'Projects needing attention',
            'Review delayed milestones.',
          ),
          const SizedBox(height: 17),
          _buildInsightRow(
            Icons.calendar_month_rounded,
            AppColors.blue,
            'Upcoming deadlines',
            'Check milestones due this week.',
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => selectPage(4),
              icon: const Icon(Icons.bar_chart_rounded),
              label: const Text('View Project Reports'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.border),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightRow(
    IconData icon,
    Color color,
    String title,
    String description,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 21),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.navy,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                description,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFooter() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'ProjectMentor AI  •  Guide students. Track progress. Build success.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.muted,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}
