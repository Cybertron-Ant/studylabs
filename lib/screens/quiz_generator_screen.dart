import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dreamflow/services/ai_service.dart';
import 'package:dreamflow/theme.dart';
import 'package:dreamflow/widgets/custom_button.dart';
import 'package:dreamflow/providers/study_history_provider.dart';

class QuizGeneratorScreen extends StatefulWidget {
  const QuizGeneratorScreen({super.key});

  @override
  State<QuizGeneratorScreen> createState() => _QuizGeneratorScreenState();
}

class _QuizGeneratorScreenState extends State<QuizGeneratorScreen> with SingleTickerProviderStateMixin {
  final AIService _aiService = AIService();
  late AnimationController _animationController;
  final subjects = [
    {'name': 'Mathematics', 'icon': Icons.calculate, 'color': const Color(0xFF4A6FE4)},
    {'name': 'English', 'icon': Icons.menu_book, 'color': const Color(0xFF5E17EB)},
    {'name': 'Science', 'icon': Icons.science, 'color': const Color(0xFF2DCB88)},
    {'name': 'History', 'icon': Icons.history_edu, 'color': const Color(0xFFFF8A65)},
    {'name': 'Geography', 'icon': Icons.public, 'color': const Color(0xFF9C27B0)},
    {'name': 'Biology', 'icon': Icons.biotech, 'color': const Color(0xFF009688)},
    {'name': 'Chemistry', 'icon': Icons.science, 'color': const Color(0xFFE91E63)},
    {'name': 'Physics', 'icon': Icons.bolt, 'color': const Color(0xFF607D8B)},
  ];
  
  String _selectedSubject = '';
  int _questionCount = 5;
  String _difficulty = 'medium';
  List<Map<String, dynamic>> _quizQuestions = [];
  bool _isLoading = false;
  bool _isQuizGenerated = false;
  int _currentQuestionIndex = 0;
  int _score = 0;
  List<int> _userAnswers = [];
  bool _showResults = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _generateQuiz() async {
    if (_selectedSubject.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a subject')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _quizQuestions = [];
      _isQuizGenerated = false;
      _currentQuestionIndex = 0;
      _score = 0;
      _userAnswers = [];
      _showResults = false;
    });

    try {
      final resultBuffer = StringBuffer();
      
      // Use streaming to show progress
      await for (final chunk in _aiService.generateQuizStream(_selectedSubject, _questionCount, _difficulty)) {
        resultBuffer.write(chunk);
        // Show progress in UI
        if (mounted) {
          setState(() {
            // Could show partial progress here if needed
          });
        }
      }
      
      final result = resultBuffer.toString();
      
      // Parse the JSON response
      // The response might come in different formats, so we need to handle it carefully
      try {
        // Try to extract JSON if it's wrapped in text
        final jsonRegExp = RegExp(r'\{[\s\S]*\}');
        final match = jsonRegExp.firstMatch(result);
        
        if (match != null) {
          final jsonStr = match.group(0);
          final jsonData = jsonDecode(jsonStr!);
          
          if (jsonData.containsKey('questions') && jsonData['questions'] is List) {
            final List<dynamic> questions = jsonData['questions'];
            setState(() {
              _quizQuestions = questions.map((q) => q as Map<String, dynamic>).toList();
              _userAnswers = List.filled(_quizQuestions.length, -1);
              _isQuizGenerated = true;
              _isLoading = false;
            });
            return;
          }
        }
        
        // If the above didn't work, handle plain text format
        // Split the response into questions
        final List<Map<String, dynamic>> parsedQuestions = _parseQuestionsFromText(result);
        
        if (parsedQuestions.isNotEmpty) {
          setState(() {
            _quizQuestions = parsedQuestions;
            _userAnswers = List.filled(_quizQuestions.length, -1);
            _isQuizGenerated = true;
            _isLoading = false;
          });
          return;
        }
        
        throw Exception('Could not parse quiz questions');
      } catch (parseError) {
        print('Error parsing quiz: $parseError');
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error parsing quiz. Please try again')),
        );
      }
    } catch (e) {
      print('Error generating quiz: $e');
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error generating quiz. Please try again')),
      );
    }
  }

  List<Map<String, dynamic>> _parseQuestionsFromText(String text) {
    final List<Map<String, dynamic>> questions = [];
    
    // Try to identify questions by looking for patterns like "1." or "Question 1:"
    final questionRegExp = RegExp(r'(?:^|\n)(?:\d+\.|Question \d+:)\s*(.+?)(?=(?:\n(?:\d+\.|Question \d+:)|$))', dotAll: true);
    final matches = questionRegExp.allMatches(text);
    
    for (final match in matches) {
      final questionText = match.group(1)?.trim() ?? '';
      if (questionText.isEmpty) continue;
      
      // Try to extract options (A, B, C, D format)
      final optionsRegExp = RegExp(r'(?:^|\n)([A-D])\s*[.)]\s*(.+?)(?=(?:\n[A-D]\s*[.)]|$))', dotAll: true);
      final optionMatches = optionsRegExp.allMatches(questionText);
      
      final List<String> options = [];
      if (optionMatches.isNotEmpty) {
        for (final optionMatch in optionMatches) {
          final optionText = optionMatch.group(2)?.trim() ?? '';
          options.add(optionText);
        }
      }
      
      // Try to extract correct answer
      final answerRegExp = RegExp(r'(?:correct answer[:\s]+)([A-D])|(?:answer[:\s]+)([A-D])', caseSensitive: false);
      final answerMatch = answerRegExp.firstMatch(questionText);
      
      int correctIndex = 0;
      if (answerMatch != null) {
        final answer = (answerMatch.group(1) ?? answerMatch.group(2) ?? 'A');
        correctIndex = answer.codeUnitAt(0) - 'A'.codeUnitAt(0);
      }
      
      // Extract just the question part (before the options)
      String cleanQuestionText = questionText;
      final firstOptionIndex = questionText.indexOf(RegExp(r'\n[A-D]\s*[.)]'));
      if (firstOptionIndex > 0) {
        cleanQuestionText = questionText.substring(0, firstOptionIndex).trim();
      }
      
      // Only add if we have at least 2 options
      if (options.length >= 2) {
        questions.add({
          'question': cleanQuestionText,
          'options': options,
          'correctAnswerIndex': correctIndex < options.length ? correctIndex : 0,
        });
      }
    }
    
    return questions;
  }

  void _selectAnswer(int questionIndex, int answerIndex) {
    setState(() {
      _userAnswers[questionIndex] = answerIndex;
    });
  }

  void _nextQuestion() {
    if (_currentQuestionIndex < _quizQuestions.length - 1) {
      setState(() {
        _currentQuestionIndex++;
      });
    } else {
      _finishQuiz();
    }
  }

  void _previousQuestion() {
    if (_currentQuestionIndex > 0) {
      setState(() {
        _currentQuestionIndex--;
      });
    }
  }

  void _finishQuiz() {
    // Calculate score
    int score = 0;
    for (int i = 0; i < _quizQuestions.length; i++) {
      if (_userAnswers[i] == _quizQuestions[i]['correctAnswerIndex']) {
        score++;
      }
    }

    setState(() {
      _score = score;
      _showResults = true;
    });
    
    // Save to history
    final historyProvider = Provider.of<StudyHistoryProvider>(context, listen: false);
    historyProvider.addToHistory({
      'type': 'quiz',
      'subject': _selectedSubject,
      'difficulty': _difficulty,
      'score': '$_score/${_quizQuestions.length}',
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  void _resetQuiz() {
    setState(() {
      _isQuizGenerated = false;
      _selectedSubject = '';
      _showResults = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quiz Generator'),
        elevation: 0,
      ),
      body: _isLoading
          ? _buildLoadingState()
          : _isQuizGenerated
              ? _showResults
                  ? _buildResultsView()
                  : _buildQuizView()
              : _buildSubjectSelector(),
    );
  }

  Widget _buildSubjectSelector() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Select a Subject',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 1.2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              itemCount: subjects.length,
              itemBuilder: (context, index) {
                final subject = subjects[index];
                final isSelected = _selectedSubject == subject['name'];

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedSubject = subject['name'] as String;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? (subject['color'] as Color)
                          : Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected
                            ? Colors.transparent
                            : (subject['color'] as Color).withOpacity(0.5),
                        width: 2,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: (subject['color'] as Color).withOpacity(0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          subject['icon'] as IconData,
                          size: 40,
                          color: isSelected
                              ? Colors.white
                              : subject['color'] as Color,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          subject['name'] as String,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isSelected
                                ? Colors.white
                                : Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 32),
            Text(
              'Number of Questions',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: Theme.of(context).colorScheme.primary,
                inactiveTrackColor: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                thumbColor: Theme.of(context).colorScheme.secondary,
                trackHeight: 4.0,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8.0),
              ),
              child: Slider(
                value: _questionCount.toDouble(),
                min: 3,
                max: 10,
                divisions: 7,
                label: _questionCount.toString(),
                onChanged: (value) {
                  setState(() {
                    _questionCount = value.toInt();
                  });
                },
              ),
            ),
            Text(
              '$_questionCount questions',
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Text(
              'Difficulty Level',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildDifficultyChip('easy', 'Easy'),
                _buildDifficultyChip('medium', 'Medium'),
                _buildDifficultyChip('hard', 'Hard'),
              ],
            ),
            const SizedBox(height: 32),
            CustomButton(
              text: 'Generate Quiz',
              icon: Icons.quiz,
              onPressed: _generateQuiz,
              isPrimary: true,
              isFullWidth: true,
              hasGradient: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDifficultyChip(String value, String label) {
    final isSelected = _difficulty == value;
    final theme = Theme.of(context);

    Color backgroundColor;
    if (value == 'easy') {
      backgroundColor = Colors.green;
    } else if (value == 'medium') {
      backgroundColor = Colors.orange;
    } else {
      backgroundColor = Colors.red;
    }

    return GestureDetector(
      onTap: () {
        setState(() {
          _difficulty = value;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? backgroundColor : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: isSelected ? Colors.transparent : backgroundColor.withOpacity(0.5),
            width: 2,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.white : backgroundColor,
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.quiz,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(height: 24),
          const CircularProgressIndicator(),
          const SizedBox(height: 24),
          Text(
            'Generating $_selectedSubject Quiz...',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Creating $_questionCount $_difficulty difficulty questions',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildQuizView() {
    if (_quizQuestions.isEmpty) {
      return const Center(child: Text('No questions available'));
    }

    final currentQuestion = _quizQuestions[_currentQuestionIndex];
    final questionText = currentQuestion['question'] ?? 'Question not available';
    final List<dynamic> options = currentQuestion['options'] ?? [];
    final userAnswer = _userAnswers[_currentQuestionIndex];

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Quiz progress
          LinearProgressIndicator(
            value: (_currentQuestionIndex + 1) / _quizQuestions.length,
            backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.2),
            valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).colorScheme.primary),
            borderRadius: BorderRadius.circular(2),
          ),
          const SizedBox(height: 8),
          Text(
            'Question ${_currentQuestionIndex + 1} of ${_quizQuestions.length}',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          
          // Question
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                questionText,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          
          // Options
          Expanded(
            child: ListView.builder(
              itemCount: options.length,
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Card(
                    elevation: userAnswer == index ? 4 : 1,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: InkWell(
                      onTap: () => _selectAnswer(_currentQuestionIndex, index),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(16.0),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: userAnswer == index
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.surface,
                        ),
                        child: Row(
                          children: [
                            // Option letter
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: userAnswer == index
                                    ? Colors.white
                                    : Theme.of(context).colorScheme.primary.withOpacity(0.1),
                              ),
                              child: Center(
                                child: Text(
                                  String.fromCharCode(65 + index), // A, B, C, D
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: userAnswer == index
                                        ? Theme.of(context).colorScheme.primary
                                        : Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            // Option text
                            Expanded(
                              child: Text(
                                options[index].toString(),
                                style: TextStyle(
                                  color: userAnswer == index
                                      ? Colors.white
                                      : Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                            ),
                            // Selected indicator
                            if (userAnswer == index)
                              const Icon(
                                Icons.check_circle,
                                color: Colors.white,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          
          // Navigation buttons
          Padding(
            padding: const EdgeInsets.only(top: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (_currentQuestionIndex > 0)
                  ElevatedButton.icon(
                    onPressed: _previousQuestion,
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Previous'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.surface,
                      foregroundColor: Theme.of(context).colorScheme.primary,
                    ),
                  )
                else
                  const SizedBox(),
                ElevatedButton.icon(
                  onPressed: _nextQuestion,
                  icon: _currentQuestionIndex < _quizQuestions.length - 1
                      ? const Icon(Icons.arrow_forward)
                      : const Icon(Icons.check_circle),
                  label: Text(
                    _currentQuestionIndex < _quizQuestions.length - 1
                        ? 'Next'
                        : 'Finish',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultsView() {
    final theme = Theme.of(context);
    final percentScore = (_score / _quizQuestions.length) * 100;
    
    Color resultColor;
    String resultMessage;
    
    if (percentScore >= 80) {
      resultColor = Colors.green;
      resultMessage = 'Excellent! You\'ve mastered this subject!';
    } else if (percentScore >= 60) {
      resultColor = Colors.amber;
      resultMessage = 'Good job! Keep practicing to improve!';
    } else {
      resultColor = Colors.red;
      resultMessage = 'Keep studying! You\'ll do better next time.';
    }

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'Quiz Results',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 32),
          Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppTheme.primaryGradient,
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.primary.withOpacity(0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$_score/${_quizQuestions.length}',
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    '${percentScore.round()}%',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),
          Text(
            resultMessage,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: resultColor,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Subject: $_selectedSubject',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            'Difficulty: ${_difficulty[0].toUpperCase() + _difficulty.substring(1)}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _showResults = false;
                  });
                },
                icon: const Icon(Icons.visibility),
                label: const Text('Review Answers'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.surface,
                  foregroundColor: theme.colorScheme.primary,
                ),
              ),
              ElevatedButton.icon(
                onPressed: _resetQuiz,
                icon: const Icon(Icons.refresh),
                label: const Text('New Quiz'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_score < _quizQuestions.length) ...[  
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16.0),
              child: Text(
                'Areas to Improve:',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: _quizQuestions.length,
                itemBuilder: (context, index) {
                  final question = _quizQuestions[index];
                  final userAnswer = _userAnswers[index];
                  final correctAnswer = question['correctAnswerIndex'] as int;
                  
                  // Only show incorrect answers
                  if (userAnswer == correctAnswer) return Container();
                  
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8.0),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            question['question'],
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: 8),
                          if (userAnswer >= 0) ...[  
                            Row(
                              children: [
                                const Icon(Icons.close, color: Colors.red, size: 16),
                                const SizedBox(width: 4),
                                Text(
                                  'Your answer: ${String.fromCharCode(65 + userAnswer)}',
                                  style: const TextStyle(color: Colors.red),
                                ),
                              ],
                            ),
                          ],
                          Row(
                            children: [
                              const Icon(Icons.check, color: Colors.green, size: 16),
                              const SizedBox(width: 4),
                              Text(
                                'Correct answer: ${String.fromCharCode(65 + correctAnswer)}',
                                style: const TextStyle(color: Colors.green),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}