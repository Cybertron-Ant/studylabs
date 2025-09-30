import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:dreamflow/theme.dart';
import 'package:dreamflow/widgets/custom_button.dart';
import 'package:dreamflow/widgets/ai_chat_interface.dart';
import 'package:dreamflow/services/ai_service.dart';

class WritingAssistantScreen extends StatefulWidget {
  const WritingAssistantScreen({super.key});

  @override
  State<WritingAssistantScreen> createState() => _WritingAssistantScreenState();
}

class _WritingAssistantScreenState extends State<WritingAssistantScreen> {
  final AIService _aiService = AIService();
  final TextEditingController _textController = TextEditingController();
  String _selectedAction = 'enhance';
  bool _isLoading = false;

  final List<Map<String, dynamic>> _actions = [
    {
      'id': 'enhance',
      'title': 'Enhance',
      'description': 'Improve vocabulary and clarity',
      'icon': Icons.auto_fix_high,
      'color': const Color(0xFF4CAF50),
    },
    {
      'id': 'paraphrase',
      'title': 'Paraphrase',
      'description': 'Rewrite with different words',
      'icon': Icons.refresh,
      'color': const Color(0xFF2196F3),
    },
    {
      'id': 'expand',
      'title': 'Expand',
      'description': 'Add more details and examples',
      'icon': Icons.expand_more,
      'color': const Color(0xFFFF9800),
    },
  ];

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<String> _handleTextSubmit(String text) async {
    if (text.trim().isEmpty) {
      return 'Please enter some text to improve.';
    }
    return await _aiService.enhanceWriting(text, _selectedAction);
  }

  Stream<String> _handleTextSubmitStream(String text) async* {
    if (text.trim().isEmpty) {
      yield 'Please enter some text to improve.';
      return;
    }
    yield* _aiService.enhanceWritingStream(text, _selectedAction);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Writing Assistant'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: theme.colorScheme.onSurface,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        children: [
          // Header with action selection
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF5E17EB), Color(0xFF8045FF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(24),
                bottomRight: Radius.circular(24),
              ),
            ),
            child: Column(
              children: [
                const SizedBox(height: 20),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.edit_document,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Writing Assistant',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Improve your writing with AI-powered suggestions and enhancements',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.white.withOpacity(0.9),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                // Action selection
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Select Action',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 100,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _actions.length,
                          itemBuilder: (context, index) {
                            final action = _actions[index];
                            final isSelected = _selectedAction == action['id'];
                            
                            return Container(
                              margin: const EdgeInsets.only(right: 12),
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedAction = action['id'];
                                  });
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width: 120,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? Colors.white.withOpacity(0.2)
                                        : Colors.white.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isSelected
                                          ? Colors.white.withOpacity(0.6)
                                          : Colors.white.withOpacity(0.2),
                                      width: isSelected ? 2 : 1,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        action['icon'],
                                        color: Colors.white,
                                        size: 24,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        action['title'],
                                        style: theme.textTheme.bodyMedium?.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        action['description'],
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color: Colors.white.withOpacity(0.8),
                                        ),
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // Chat interface
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: AIChatInterface(
                  title: 'Writing Assistant',
                  inputHint: 'Paste your text here to improve...',
                  icon: Icons.edit_document,
                  onSubmit: _handleTextSubmit,
                  onSubmitStream: _handleTextSubmitStream,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}