
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'login_page.dart';
import 'register_page.dart';

class LandingPage extends StatefulWidget {
  final VoidCallback? onLogin;
  final VoidCallback? onRegister;

  const LandingPage({
    super.key,
    this.onLogin,
    this.onRegister,
  });

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage>
    with TickerProviderStateMixin {
  late final AnimationController _introController;
  late final AnimationController _floatController;
  late final AnimationController _pulseController;

  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  final ScrollController _scrollController = ScrollController();
  final GlobalKey _featuresKey = GlobalKey();
  final GlobalKey _stepsKey = GlobalKey();

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _fade = CurvedAnimation(
      parent: _introController,
      curve: Curves.easeOut,
    );

    _slide = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introController,
        curve: Curves.easeOutCubic,
      ),
    );

    _introController.forward();
  }

  @override
  void dispose() {
    _introController.dispose();
    _floatController.dispose();
    _pulseController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollTo(GlobalKey key) {
    final target = key.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeInOut,
        alignment: 0.05,
      );
    }
  }

  
void _login() {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => const LoginPage(),
    ),
  );
}

void _register() {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => const RegisterPage(),
    ),
  );
}


  void message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.navy,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final mobile = constraints.maxWidth < 700;

          return SingleChildScrollView(
            controller: _scrollController,
            child: Column(
              children: [
                _navigation(mobile),
                _hero(mobile),
                _features(mobile),
                _steps(mobile),
                _studentBenefits(mobile),
                _callToAction(mobile),
                _footer(mobile),
              ],
            ),
          );
        },
      ),
    );
  }

  // NAVIGATION

  Widget _navigation(bool mobile) {
    return Container(
      color: AppColors.surface,
      padding: EdgeInsets.symmetric(
        horizontal: mobile ? 16 : 55,
        vertical: 15,
      ),
      child: Row(
        children: [
          Container(
            height: 45,
            width: 45,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.blue],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.school_rounded,
              color: Colors.white,
              size: 27,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ProjectMentor AI',
                  style: TextStyle(
                    color: AppColors.navy,
                    fontSize: mobile ? 16 : 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (!mobile)
                  const Text(
                    'Your academic project companion',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
          if (!mobile) ...[
            _navLink('Home', () {
              _scrollController.animateTo(
                0,
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeInOut,
              );
            }),
            _navLink('Features', () => _scrollTo(_featuresKey)),
            _navLink('How It Works', () => _scrollTo(_stepsKey)),
            const SizedBox(width: 10),
          ],
          OutlinedButton(
            onPressed: _login,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.navy,
              backgroundColor: Colors.white,
              side: const BorderSide(
                color: AppColors.navy,
                width: 1.3,
              ),
              padding: EdgeInsets.symmetric(
                horizontal: mobile ? 12 : 22,
                vertical: 15,
              ),
              shape: const StadiumBorder(),
            ),
            child: const Text('Login'),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: _register,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.navy,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(
                horizontal: mobile ? 12 : 22,
                vertical: 15,
              ),
              shape: const StadiumBorder(),
            ),
            child: const Text('Register'),
          ),
        ],
      ),
    );
  }

  Widget _navLink(String text, VoidCallback onPressed) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.navy,
      ),
      child: Text(text),
    );
  }

  // ANIMATED HERO

  Widget _hero(bool mobile) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        mobile ? 22 : 60,
        mobile ? 48 : 72,
        mobile ? 22 : 60,
        65,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.paleBlue,
            AppColors.background,
          ],
        ),
      ),
      child: FadeTransition(
        opacity: _fade,
        child: SlideTransition(
          position: _slide,
          child: Column(
            children: [
              AnimatedBuilder(
                animation: _floatController,
                builder: (context, child) {
                  return Transform.translate(
                    offset: Offset(
                      0,
                      math.sin(_floatController.value * math.pi) * 8,
                    ),
                    child: child,
                  );
                },
                child: Container(
                  height: 78,
                  width: 78,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.border),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.blue.withValues(alpha: 0.10),
                        blurRadius: 22,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    size: 40,
                    color: AppColors.blue,
                  ),
                ),
              ),
              const SizedBox(height: 25),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 17,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Text(
                  'YOUR PERSONAL AI PROJECT GUIDE',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              const SizedBox(height: 25),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(
                      fontSize: mobile ? 34 : 53,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                      color: AppColors.navy,
                    ),
                    children: const [
                      TextSpan(text: 'Turn Your Ideas Into\n'),
                      TextSpan(
                        text: 'Successful Projects',
                        style: TextStyle(
                          color: AppColors.blue,
                        ),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 23),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 790),
                child: Text(
                  'Every great project starts with an idea. Get the guidance '
                  'you need to plan your work, learn the right skills, '
                  'track your progress, and build with confidence.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: mobile ? 15 : 18,
                    height: 1.8,
                  ),
                ),
              ),
              const SizedBox(height: 30),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 14,
                runSpacing: 12,
                children: [
                  FilledButton.icon(
                    onPressed: _register,
                    icon: const Icon(Icons.rocket_launch_rounded),
                    label: const Text('Get Started'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.navy,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 19,
                      ),
                      shape: const StadiumBorder(),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _scrollTo(_featuresKey),
                    icon: const Icon(Icons.explore_outlined),
                    label: const Text('Explore Features'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.navy,
                      side: const BorderSide(
                        color: AppColors.navy,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 25,
                        vertical: 19,
                      ),
                      shape: const StadiumBorder(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 22,
                runSpacing: 12,
                children: const [
                  _Benefit(text: 'Personalized roadmap'),
                  _Benefit(text: 'Skill-gap guidance'),
                  _Benefit(text: 'Project risk alerts'),
                ],
              ),
              const SizedBox(height: 45),
              _studentPreview(mobile),
            ],
          ),
        ),
      ),
    );
  }

  // STUDENT PROJECT PREVIEW

  Widget _studentPreview(bool mobile) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 920),
      child: Container(
        padding: EdgeInsets.all(mobile ? 20 : 30),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.blue.withValues(alpha: 0.08),
              blurRadius: 30,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.primaryLight,
                  child: Icon(
                    Icons.person_outline_rounded,
                    color: AppColors.primary,
                    size: 28,
                  ),
                ),
                SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your project journey',
                        style: TextStyle(
                          color: AppColors.navy,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'One step at a time, with AI guidance',
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.auto_awesome,
                  color: AppColors.blue,
                  size: 28,
                ),
              ],
            ),
            const SizedBox(height: 28),
            _journeyItem(
              '01',
              'Start with your idea',
              'Describe the problem you want to solve.',
              Icons.lightbulb_outline_rounded,
              AppColors.blue,
            ),
            _journeyItem(
              '02',
              'Get your project roadmap',
              'Break your work into achievable milestones.',
              Icons.route_rounded,
              AppColors.primary,
            ),
            _journeyItem(
              '03',
              'Build, learn and improve',
              'Track your work and identify the next step.',
              Icons.trending_up_rounded,
              AppColors.teal,
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: AppColors.paleBlue,
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.tips_and_updates_outlined,
                    color: AppColors.blue,
                    size: 25,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Your goal: make steady progress, build your skills, '
                      'and finish your project with confidence.',
                      style: TextStyle(
                        color: AppColors.navy,
                        height: 1.5,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Illustrative preview of the project journey.',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _journeyItem(
    String number,
    String title,
    String description,
    IconData icon,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 25),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$number  $title',
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: const TextStyle(
                    color: AppColors.muted,
                    height: 1.5,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // FEATURES

  Widget _features(bool mobile) {
    final features = [
      _FeatureData(
        icon: Icons.psychology_alt_rounded,
        title: 'AI Project Planning',
        description:
            'Turn a rough idea into a clear project scope and actionable plan.',
        color: AppColors.blue,
      ),
      _FeatureData(
        icon: Icons.route_rounded,
        title: 'Personalized Roadmap',
        description:
            'Follow week-by-week milestones designed around your goals.',
        color: AppColors.primary,
      ),
      _FeatureData(
        icon: Icons.school_outlined,
        title: 'Skill-Gap Guidance',
        description:
            'Discover what you need to learn and focus on relevant skills.',
        color: AppColors.teal,
      ),
      _FeatureData(
        icon: Icons.shield_outlined,
        title: 'Early Risk Alerts',
        description:
            'Identify possible delays and challenges before they grow.',
        color: AppColors.cyan,
      ),
      _FeatureData(
        icon: Icons.chat_bubble_outline_rounded,
        title: 'AI Project Mentor',
        description:
            'Ask questions and get support as your project develops.',
        color: AppColors.blue,
      ),
      _FeatureData(
        icon: Icons.description_outlined,
        title: 'Report Assistance',
        description:
            'Organize your project details for reports and presentations.',
        color: AppColors.primary,
      ),
    ];

    return Container(
      key: _featuresKey,
      width: double.infinity,
      color: Colors.white,
      padding: EdgeInsets.symmetric(
        horizontal: mobile ? 22 : 65,
        vertical: mobile ? 55 : 80,
      ),
      child: Column(
        children: [
          const _SectionHeading(
            eyebrow: 'MADE FOR STUDENTS',
            title: 'Everything you need to build with confidence',
            subtitle:
                'From the first idea to the final report, get help with '
                'the important steps of your academic project.',
          ),
          const SizedBox(height: 38),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth < 600
                  ? 1
                  : constraints.maxWidth < 1000
                      ? 2
                      : 3;
              final width =
                  (constraints.maxWidth - (columns - 1) * 20) / columns;

              return Wrap(
                spacing: 20,
                runSpacing: 20,
                children: features.map((feature) {
                  return SizedBox(
                    width: width,
                    child: _FeatureCard(data: feature),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  // HOW IT WORKS

  Widget _steps(bool mobile) {
    final steps = [
      _StepData(
        number: '01',
        icon: Icons.lightbulb_outline_rounded,
        title: 'Share your idea',
        description:
            'Tell us what you want to build and what you already know.',
      ),
      _StepData(
        number: '02',
        icon: Icons.account_tree_outlined,
        title: 'Create your roadmap',
        description:
            'Get suggested technologies, scope, and milestones.',
      ),
      _StepData(
        number: '03',
        icon: Icons.trending_up_rounded,
        title: 'Track your progress',
        description:
            'Review your work and find your next best step.',
      ),
      _StepData(
        number: '04',
        icon: Icons.workspace_premium_outlined,
        title: 'Present your work',
        description:
            'Organize project information for your final report.',
      ),
    ];

    return Container(
      key: _stepsKey,
      width: double.infinity,
      color: AppColors.background,
      padding: EdgeInsets.symmetric(
        horizontal: mobile ? 22 : 65,
        vertical: mobile ? 55 : 80,
      ),
      child: Column(
        children: [
          const _SectionHeading(
            eyebrow: 'HOW IT WORKS',
            title: 'Four steps to get moving',
            subtitle:
                'A simple process that helps you understand what to do '
                'now and what comes next.',
          ),
          const SizedBox(height: 38),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth < 650
                  ? 1
                  : constraints.maxWidth < 1050
                      ? 2
                      : 4;
              final width =
                  (constraints.maxWidth - (columns - 1) * 18) / columns;

              return Wrap(
                spacing: 18,
                runSpacing: 18,
                children: steps.map((step) {
                  return SizedBox(
                    width: width,
                    child: _StepCard(data: step),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  // STUDENT BENEFITS

  Widget _studentBenefits(bool mobile) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: EdgeInsets.symmetric(
        horizontal: mobile ? 22 : 65,
        vertical: mobile ? 55 : 75,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked = constraints.maxWidth < 800;

          final text = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'YOUR PROJECT, YOUR PROGRESS',
                style: TextStyle(
                  color: AppColors.teal,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 15),
              Text(
                'Feel less overwhelmed. Make more progress.',
                style: TextStyle(
                  color: AppColors.navy,
                  fontSize: mobile ? 29 : 37,
                  height: 1.25,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Academic projects can feel challenging when you are '
                'unsure where to start. ProjectMentor AI helps you '
                'organize the work, identify what you need to learn, '
                'and plan your next steps.',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 15,
                  height: 1.8,
                ),
              ),
              const SizedBox(height: 24),
              const _CheckLine(
                text: 'Know what to work on each week',
              ),
              const _CheckLine(
                text: 'Understand your learning gaps',
              ),
              const _CheckLine(
                text: 'Spot possible delays early',
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _register,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: const Text('Start Your Project'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 18,
                  ),
                  shape: const StadiumBorder(),
                ),
              ),
            ],
          );

          final visual = AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(
                  0,
                  math.sin(_pulseController.value * math.pi) * 4,
                ),
                child: child,
              );
            },
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.paleBlue,
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.track_changes_rounded,
                        color: AppColors.blue,
                        size: 29,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Your next milestones',
                          style: TextStyle(
                            color: AppColors.navy,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 25),
                  _milestone(
                    'Project planning',
                    'Define your goals',
                    true,
                  ),
                  _milestone(
                    'Core development',
                    'Build the main features',
                    false,
                  ),
                  _milestone(
                    'Testing and report',
                    'Validate and document',
                    false,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.tips_and_updates_outlined,
                          color: AppColors.teal,
                          size: 25,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Small, consistent steps can make a big '
                            'project feel manageable.',
                            style: TextStyle(
                              color: AppColors.navy,
                              height: 1.5,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Example milestones — not live project data.',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          );

          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                text,
                const SizedBox(height: 32),
                visual,
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: text),
              const SizedBox(width: 45),
              Expanded(child: visual),
            ],
          );
        },
      ),
    );
  }

  Widget _milestone(String title, String subtitle, bool complete) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 21),
      child: Row(
        children: [
          Icon(
            complete
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: complete ? AppColors.teal : AppColors.blue,
            size: 25,
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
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
        ],
      ),
    );
  }

  // CALL TO ACTION

  Widget _callToAction(bool mobile) {
    return Container(
      width: double.infinity,
      color: AppColors.background,
      padding: EdgeInsets.fromLTRB(
        mobile ? 18 : 35,
        25,
        mobile ? 18 : 35,
        30,
      ),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: mobile ? 22 : 45,
          vertical: mobile ? 42 : 55,
        ),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.navy,
              AppColors.primary,
            ],
          ),
          borderRadius: BorderRadius.circular(27),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.rocket_launch_rounded,
              color: Color(0xFFB9E5FF),
              size: 43,
            ),
            const SizedBox(height: 20),
            Text(
              'Ready to bring your idea to life?',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: mobile ? 25 : 34,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Start planning your next academic project today.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFFE5F2FF),
                fontSize: 15,
                height: 1.7,
              ),
            ),
            const SizedBox(height: 27),
            FilledButton.icon(
              onPressed: _register,
              icon: const Icon(Icons.arrow_forward_rounded),
              label: const Text('Create Your Account'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.navy,
                padding: const EdgeInsets.symmetric(
                  horizontal: 27,
                  vertical: 18,
                ),
                shape: const StadiumBorder(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // FOOTER

  Widget _footer(bool mobile) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(
        horizontal: 24,
        vertical: 30,
      ),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.school_rounded,
                color: AppColors.navy,
                size: 28,
              ),
              SizedBox(width: 9),
              Text(
                'ProjectMentor AI',
                style: TextStyle(
                  color: AppColors.navy,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Plan smarter. Learn faster. Build better.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 22),
          const Divider(color: AppColors.border),
          const SizedBox(height: 12),
          const Text(
            '© ProjectMentor AI • Built for student success',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

// REUSABLE WIDGETS

class _Benefit extends StatelessWidget {
  final String text;

  const _Benefit({required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.check_circle_rounded,
          color: AppColors.teal,
          size: 19,
        ),
        const SizedBox(width: 7),
        Text(
          text,
          style: const TextStyle(
            color: AppColors.navy,
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String subtitle;

  const _SectionHeading({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          eyebrow,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.teal,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 14),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.navy,
              fontSize: 30,
              fontWeight: FontWeight.bold,
              height: 1.3,
            ),
          ),
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 750),
          child: Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 15,
              height: 1.7,
            ),
          ),
        ),
      ],
    );
  }
}

class _FeatureData {
  final IconData icon;
  final String title;
  final String description;
  final Color color;

  const _FeatureData({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
  });
}

class _FeatureCard extends StatefulWidget {
  final _FeatureData data;

  const _FeatureCard({required this.data});

  @override
  State<_FeatureCard> createState() => _FeatureCardState();
}

class _FeatureCardState extends State<_FeatureCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final data = widget.data;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(
          0,
          _hovered ? -6 : 0,
          0,
        ),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _hovered ? data.color : AppColors.border,
          ),
          boxShadow: [
            BoxShadow(
              color: data.color.withValues(
                alpha: _hovered ? 0.12 : 0.035,
              ),
              blurRadius: _hovered ? 23 : 12,
              offset: Offset(0, _hovered ? 9 : 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 54,
              width: 54,
              decoration: BoxDecoration(
                color: data.color.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                data.icon,
                color: data.color,
                size: 28,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              data.title,
              style: const TextStyle(
                color: AppColors.navy,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              data.description,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 14,
                height: 1.7,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepData {
  final String number;
  final IconData icon;
  final String title;
  final String description;

  const _StepData({
    required this.number,
    required this.icon,
    required this.title,
    required this.description,
  });
}

class _StepCard extends StatefulWidget {
  final _StepData data;

  const _StepCard({required this.data});

  @override
  State<_StepCard> createState() => _StepCardState();
}

class _StepCardState extends State<_StepCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final data = widget.data;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(
          0,
          _hovered ? -5 : 0,
          0,
        ),
        padding: const EdgeInsets.all(23),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _hovered ? AppColors.blue : AppColors.border,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.blue.withValues(
                alpha: _hovered ? 0.09 : 0.025,
              ),
              blurRadius: _hovered ? 20 : 10,
              offset: Offset(0, _hovered ? 8 : 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  height: 48,
                  width: 48,
                  decoration: BoxDecoration(
                    color: AppColors.navy,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    data.icon,
                    color: Colors.white,
                    size: 25,
                  ),
                ),
                const Spacer(),
                Text(
                  data.number,
                  style: const TextStyle(
                    color: AppColors.blue,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Text(
              data.title,
              style: const TextStyle(
                color: AppColors.navy,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              data.description,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 14,
                height: 1.7,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CheckLine extends StatelessWidget {
  final String text;

  const _CheckLine({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.check_circle_rounded,
            color: AppColors.teal,
            size: 21,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppColors.navy,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
