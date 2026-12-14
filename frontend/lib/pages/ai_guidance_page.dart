
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class AiGuidancePage extends StatefulWidget {
  const AiGuidancePage({super.key});

  @override
  State<AiGuidancePage> createState() => _AiGuidancePageState();
}

class _AiGuidancePageState extends State<AiGuidancePage> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _isTyping = false;

  final List<Map<String, dynamic>> _messages = [
    {
      'isAI': true,
      'text':
          'Hello! 👋 I am your AI Project Mentor.\n\n'
          'I can help you plan your academic project, choose technologies, '
          'solve coding problems, prepare documentation and complete milestones.\n\n'
          'What would you like help with today?',
    },
  ];

  final List<String> _suggestions = [
    'Help me plan my project',
    'Suggest a technology stack',
    'How do I complete my next milestone?',
    'Help me with project documentation',
  ];

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage([String? suggestion]) {
    final question = (suggestion ?? _controller.text).trim();

    if (question.isEmpty || _isTyping) return;

    setState(() {
      _messages.add({
        'isAI': false,
        'text': question,
      });

      _controller.clear();
      _isTyping = true;
    });

    _scrollToBottom();

    // Demo response. Replace with your FastAPI/Gemini API call later.
    Future.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;

      final response = _getDemoResponse(question);

      setState(() {
        _messages.add({
          'isAI': true,
          'text': response,
        });
        _isTyping = false;
      });

      _scrollToBottom();
    });
  }

  String _getDemoResponse(String question) {
    final q = question.toLowerCase();

    if (q.contains('technology') ||
        q.contains('tech stack') ||
        q.contains('language')) {
      return 'Here is a suggested technology stack for your academic project:\n\n'
          '1. Frontend: Flutter and Dart\n'
          '2. Backend: Python with FastAPI\n'
          '3. Database: MySQL\n'
          '4. AI/ML: Python and suitable machine learning libraries\n'
          '5. API Testing: Postman\n'
          '6. Version Control: Git and GitHub\n\n'
          'Choose technologies based on your project requirements and team skills.';
    }

    if (q.contains('milestone') || q.contains('next step')) {
      return 'Let us complete your project step by step!\n\n'
          '1. Review your current project status.\n'
          '2. Identify the pending milestone.\n'
          '3. Break it into smaller tasks.\n'
          '4. Complete and test each task.\n'
          '5. Update your documentation.\n\n'
          'Tip: Focus on one milestone at a time instead of doing everything together.';
    }

    if (q.contains('document') || q.contains('report')) {
      return 'Here is a recommended academic project report structure:\n\n'
          '1. Abstract\n'
          '2. Introduction\n'
          '3. Problem Statement\n'
          '4. Objectives\n'
          '5. Literature Survey\n'
          '6. System Architecture\n'
          '7. Technology Stack\n'
          '8. Implementation\n'
          '9. Testing and Results\n'
          '10. Conclusion and Future Scope\n\n'
          'Include diagrams, screenshots and implementation details wherever relevant.';
    }

    if (q.contains('debug') ||
        q.contains('error') ||
        q.contains('code') ||
        q.contains('flutter')) {
      return 'I can help you debug your project!\n\n'
          'Try these steps:\n'
          '1. Read the complete error message.\n'
          '2. Identify the file and line number.\n'
          '3. Check imports, variable names and brackets.\n'
          '4. Run flutter analyze.\n'
          '5. Fix the errors and run the application again.\n\n'
          'You can share your error message or code to get more specific help.';
    }

    if (q.contains('plan') ||
        q.contains('start') ||
        q.contains('project')) {
      return 'Great! Let us organize your academic project.\n\n'
          'Suggested project development stages:\n\n'
          '1. Requirement Analysis – Identify the problem and objectives.\n'
          '2. Planning – Define features and project scope.\n'
          '3. Design – Prepare architecture and database diagrams.\n'
          '4. Development – Build frontend, backend and AI modules.\n'
          '5. Integration – Connect all modules through APIs.\n'
          '6. Testing – Check functionality and fix errors.\n'
          '7. Documentation – Prepare your final project report.\n\n'
          'Start with a small working version and improve it gradually.';
    }

    return 'That is a good question!\n\n'
        'To guide you effectively, try sharing a little more information '
        'about your project, the problem you are facing, or the task you want '
        'to complete.\n\n'
        'I can help with project planning, Flutter development, Python, '
        'FastAPI, MySQL, AI/ML concepts, debugging and documentation.\n\n'
        'Note: These are demonstration responses until the live AI API is connected.';
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1050),
                      child: Column(
                        children: [
                          _buildIntro(),
                          Expanded(child: _buildChat()),
                          _buildComposer(),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 22),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF3730A3),
                  Color(0xFF2563EB),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AI Project Mentor',
                  style: TextStyle(
                    color: AppColors.navy,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Your academic project assistant',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFE2F7F3),
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Row(
              children: [
                Icon(Icons.circle, color: Color(0xFF0D9488), size: 8),
                SizedBox(width: 6),
                Text(
                  'Demo mode',
                  style: TextStyle(
                    color: Color(0xFF0D9488),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIntro() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(19),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFFE5F2FF),
              Color(0xFFF0F3FF),
            ],
          ),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              height: 52,
              width: 52,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.psychology_alt_rounded,
                color: AppColors.primary,
                size: 30,
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'How can I help you today?',
                    style: TextStyle(
                      color: AppColors.navy,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Ask questions, explore ideas and move your project forward.',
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

  Widget _buildChat() {
    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 12,
      ),
      children: [
        ..._messages.map((message) {
          return _buildMessage(
            message['text'] as String,
            message['isAI'] as bool,
          );
        }),
        if (_isTyping) _buildTypingIndicator(),
        if (_messages.length == 1) ...[
          const SizedBox(height: 14),
          const Text(
            'SUGGESTED QUESTIONS',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 9,
            runSpacing: 9,
            children: _suggestions.map((suggestion) {
              return ActionChip(
                avatar: const Icon(
                  Icons.auto_awesome,
                  color: AppColors.primary,
                  size: 15,
                ),
                label: Text(
                  suggestion,
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontSize: 12,
                  ),
                ),
                backgroundColor: Colors.white,
                side: const BorderSide(color: AppColors.border),
                onPressed: () => _sendMessage(suggestion),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildMessage(String message, bool isAI) {
    return Align(
      alignment: isAI ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 700),
        margin: const EdgeInsets.only(bottom: 17),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: isAI ? Colors.white : AppColors.primary,
          borderRadius: BorderRadius.circular(16),
          border: isAI
              ? Border.all(color: AppColors.border)
              : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isAI) ...[
              const Icon(
                Icons.auto_awesome,
                color: AppColors.primary,
                size: 19,
              ),
              const SizedBox(width: 10),
            ],
            Flexible(
              child: SelectableText(
                message,
                style: TextStyle(
                  color: isAI ? AppColors.text : Colors.white,
                  fontSize: 13,
                  height: 1.65,
                ),
              ),
            ),
            if (!isAI) ...[
              const SizedBox(width: 9),
              const Icon(
                Icons.person_rounded,
                color: Colors.white,
                size: 19,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 15),
        padding: const EdgeInsets.symmetric(
          horizontal: 17,
          vertical: 13,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 15,
              width: 15,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
            SizedBox(width: 10),
            Text(
              'Your mentor is thinking...',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComposer() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: AppColors.border),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendMessage(),
                  decoration: InputDecoration(
                    hintText: 'Ask your AI mentor anything...',
                    hintStyle: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 13,
                    ),
                    filled: true,
                    fillColor: AppColors.background,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 17,
                      vertical: 15,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: const BorderSide(
                        color: AppColors.border,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: const BorderSide(
                        color: AppColors.border,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 51,
                width: 51,
                child: FilledButton(
                  onPressed: _isTyping ? null : () => _sendMessage(),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.navy,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Icon(Icons.send_rounded, size: 21),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          const Text(
            'Demo responses only. Connect your AI API for live, project-specific guidance.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}
