import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/quiz_model.dart';
import '../services/quiz_service.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late Future<List<QuizQuestion>> futureQuestions;
  List<QuizQuestion> allQuestions = []; // Store all questions
  List<QuizQuestion> filteredQuestions = []; // Filtered questions to display
  int currentQuestionIndex = 0;
  bool isAnswerRevealed = false;
  bool isLoading = true;
  String? selectedOption; // For MCQ
  String complexityFilter = 'all'; // 'all', 'easy', 'hard'
  int? selectedGroupFilter; // Track which group is selected (null = all groups)

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  void _loadQuestions() {
    if (!mounted) return;
    setState(() {
      isLoading = true;
    });
    futureQuestions = QuizService.loadQuiz();
    futureQuestions.then((loadedQuestions) {
      if (!mounted) return;
      setState(() {
        allQuestions = loadedQuestions;
        _applyComplexityFilter();
        currentQuestionIndex = 0;
        isAnswerRevealed = false;
        selectedOption = null;
        isLoading = false;
      });
    });
  }

  void _applyComplexityFilter() {
    setState(() {
      if (complexityFilter == 'all') {
        filteredQuestions = allQuestions;
      } else if (complexityFilter == 'easy') {
        filteredQuestions = allQuestions
            .where(
              (q) =>
                  q.complexity.toLowerCase() == 'easy' || q.complexity.isEmpty,
            )
            .toList();
      } else if (complexityFilter == 'hard') {
        filteredQuestions = allQuestions
            .where((q) => q.complexity.toLowerCase() == 'hard')
            .toList();
      }

      // Reset to first question when filter changes
      currentQuestionIndex = 0;
    });
  }

  void _filterByGroup(int groupNumber) {
    setState(() {
      // Get all groups in sorted order
      Set<int> availableGroups = {};
      for (var q in allQuestions) {
        if (q.group > 0) {
          availableGroups.add(q.group);
        }
      }
      List<int> sortedGroups = availableGroups.toList()..sort();
      int groupIndex = sortedGroups.indexOf(groupNumber);

      // Rearrange groups so selected group comes first (cyclic order)
      List<int> cycleOrder = [];
      for (int i = 0; i < sortedGroups.length; i++) {
        cycleOrder.add(sortedGroups[(groupIndex + i) % sortedGroups.length]);
      }

      // Build filtered questions in cyclic order
      filteredQuestions = [];
      for (int group in cycleOrder) {
        filteredQuestions.addAll(
          allQuestions.where((q) => q.group == group).toList(),
        );
      }

      selectedGroupFilter = groupNumber;
      currentQuestionIndex = 0;
    });
    // Close the modal
    Navigator.pop(context);
  }

  void _autoAdvanceToNextGroup() {
    // Get sorted list of available groups
    Set<int> availableGroups = {};
    for (var q in allQuestions) {
      if (q.group > 0) {
        availableGroups.add(q.group);
      }
    }
    if (availableGroups.isEmpty) return;

    List<int> sortedGroups = availableGroups.toList()..sort();

    // Find current group index
    int currentGroupIndex = sortedGroups.indexOf(selectedGroupFilter ?? 0);

    // Move to next group, or loop to first if at the end
    int nextIndex =
        (currentGroupIndex >= 0 && currentGroupIndex < sortedGroups.length - 1)
        ? currentGroupIndex + 1
        : 0; // Loop back to first group

    int nextGroup = sortedGroups[nextIndex];
    setState(() {
      selectedGroupFilter = nextGroup;
      filteredQuestions = allQuestions
          .where((q) => q.group == nextGroup)
          .toList();
      currentQuestionIndex = 0;
      isAnswerRevealed = true; // Show answer when entering new group
    });
  }

  void _autoPrevToPreviousGroup() {
    // Get sorted list of available groups
    Set<int> availableGroups = {};
    for (var q in allQuestions) {
      if (q.group > 0) {
        availableGroups.add(q.group);
      }
    }
    if (availableGroups.isEmpty) return;

    List<int> sortedGroups = availableGroups.toList()..sort();

    // Find current group index
    int currentGroupIndex = sortedGroups.indexOf(selectedGroupFilter ?? 0);

    // Move to previous group, or loop to last if at the beginning
    int prevIndex = (currentGroupIndex > 0)
        ? currentGroupIndex - 1
        : sortedGroups.length - 1; // Loop to last group

    int prevGroup = sortedGroups[prevIndex];
    setState(() {
      selectedGroupFilter = prevGroup;
      filteredQuestions = allQuestions
          .where((q) => q.group == prevGroup)
          .toList();
      currentQuestionIndex =
          filteredQuestions.length - 1; // Go to last question of previous group
      isAnswerRevealed = true; // Show answer when entering new group
    });
  }

  void _toggleComplexityFilter() {
    setState(() {
      if (complexityFilter == 'all') {
        complexityFilter = 'easy';
      } else if (complexityFilter == 'easy') {
        complexityFilter = 'hard';
      } else {
        complexityFilter = 'all';
      }
      _applyComplexityFilter();
    });
  }

  void _nextQuestion() {
    if (currentQuestionIndex < filteredQuestions.length - 1) {
      setState(() {
        currentQuestionIndex++;
        isAnswerRevealed = true; // Auto-reveal correct answer when navigating
        selectedOption = null;
      });
    } else if (selectedGroupFilter != null) {
      // At the end of current group, auto-advance to next group
      _autoAdvanceToNextGroup();
    }
  }

  void _prevQuestion() {
    if (currentQuestionIndex > 0) {
      setState(() {
        currentQuestionIndex--;
        isAnswerRevealed = true; // Auto-reveal correct answer when navigating
        selectedOption = null;
      });
    } else if (selectedGroupFilter != null) {
      // At the beginning of current group, go to previous group
      _autoPrevToPreviousGroup();
    }
  }

  void _selectOption(String option) {
    setState(() {
      selectedOption = option;
      isAnswerRevealed = true;
    });
  }

  void _toggleAnswer() {
    setState(() {
      isAnswerRevealed = !isAnswerRevealed;
    });
  }

  void _jumpToQuestion(int index) {
    setState(() {
      currentQuestionIndex = index;
      isAnswerRevealed = false;
    });
    Navigator.pop(context);
  }

  double _getQuestionFontSize() => 20;

  @override
  Widget build(BuildContext context) {
    return Focus(
      onKey: (node, event) {
        if (event.isKeyPressed(LogicalKeyboardKey.escape)) {
          Navigator.pop(context);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
        body: SafeArea(
          child: isLoading
              ? const Center(child: CircularProgressIndicator())
              : filteredQuestions.isEmpty
              ? const Center(child: Text('No questions found'))
              : Column(
                  children: [
                    // Progress bar
                    LinearProgressIndicator(
                      value:
                          (currentQuestionIndex + 1) / filteredQuestions.length,
                      minHeight: 4,
                    ),
                    // Top bar: Back button, Refresh button, Group info, Easy/Hard toggle, Counter
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Back button
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.arrow_back),
                            tooltip: 'Back (ESC)',
                            color: Colors.blue,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                          const SizedBox(width: 4),
                          // Refresh button
                          IconButton(
                            onPressed: _loadQuestions,
                            icon: const Icon(Icons.refresh),
                            tooltip: 'Reload questions',
                            color: Colors.blue,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                          // Group info
                          if (!isLoading && filteredQuestions.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              child: Text(
                                'Group: ${filteredQuestions[currentQuestionIndex].group}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                          // Easy/Hard toggle button
                          Container(
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.blue, width: 2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: _toggleComplexityFilter,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  child: Text(
                                    complexityFilter == 'all'
                                        ? 'All'
                                        : complexityFilter == 'easy'
                                        ? 'Easy'
                                        : 'Hard',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.blue[700],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          // Counter
                          if (!isLoading)
                            Text(
                              '${currentQuestionIndex + 1}/${filteredQuestions.length}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                    ),
                    // Main content
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        child: GestureDetector(
                          onHorizontalDragEnd: (DragEndDetails details) {
                            const double swipeThreshold = 50;

                            if (details.primaryVelocity == null) return;

                            // Swipe right (previous question)
                            if (details.primaryVelocity! > swipeThreshold) {
                              if (currentQuestionIndex > 0) {
                                _prevQuestion();
                              }
                            }
                            // Swipe left (next question)
                            else if (details.primaryVelocity! <
                                -swipeThreshold) {
                              if (currentQuestionIndex <
                                  filteredQuestions.length - 1) {
                                _nextQuestion();
                              }
                            }
                          },
                          child: Column(
                            children: [
                              // Question Card
                              Card(
                                elevation: 2,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.blue.shade50,
                                        Colors.white,
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                  ),
                                  padding: const EdgeInsets.all(6),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        filteredQuestions[currentQuestionIndex]
                                            .question,
                                        style: TextStyle(
                                          fontSize: _getQuestionFontSize(),
                                          fontWeight: FontWeight.w600,
                                          color: Colors.black87,
                                          height: 1.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),

                              // Answer Section - MCQ or Simple Answer
                              if (filteredQuestions[currentQuestionIndex]
                                  .isMultipleChoice)
                                _buildMCQOptions(
                                  filteredQuestions[currentQuestionIndex],
                                )
                              else
                                GestureDetector(
                                  onTap: _toggleAnswer,
                                  child: Card(
                                    elevation: isAnswerRevealed ? 6 : 2,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(16),
                                        gradient: LinearGradient(
                                          colors: isAnswerRevealed
                                              ? [
                                                  Colors.green.shade50,
                                                  Colors.white,
                                                ]
                                              : [
                                                  Colors.grey.shade100,
                                                  Colors.white,
                                                ],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),
                                      ),
                                      padding: const EdgeInsets.all(20),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                'Answer:',
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                  color: isAnswerRevealed
                                                      ? Colors.green.shade700
                                                      : Colors.grey.shade600,
                                                ),
                                              ),
                                              Icon(
                                                isAnswerRevealed
                                                    ? Icons.visibility
                                                    : Icons.visibility_off,
                                                color: isAnswerRevealed
                                                    ? Colors.green.shade700
                                                    : Colors.grey.shade400,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 12),
                                          if (isAnswerRevealed)
                                            Text(
                                              filteredQuestions[currentQuestionIndex]
                                                  .answer,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                                color: Colors.black87,
                                                height: 1.6,
                                              ),
                                            )
                                          else
                                            Text(
                                              'Tap here to reveal answer',
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontStyle: FontStyle.italic,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 16),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Upcoming Questions Preview - Scrollable
                    if (currentQuestionIndex < filteredQuestions.length - 1)
                      Container(
                        height: 135,
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(
                                left: 12,
                                bottom: 8,
                              ),
                              child: Text(
                                'Upcoming Questions',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ),
                            Expanded(
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                itemCount:
                                    (filteredQuestions.length -
                                            currentQuestionIndex -
                                            1)
                                        .clamp(0, 5),
                                itemBuilder: (context, index) {
                                  final upcomingIndex =
                                      currentQuestionIndex + index + 1;
                                  final upcomingQuestion =
                                      filteredQuestions[upcomingIndex];

                                  return Container(
                                    width: 280,
                                    margin: const EdgeInsets.only(right: 12),
                                    child: Card(
                                      elevation: 1,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          gradient: LinearGradient(
                                            colors: [
                                              Colors.grey.shade50,
                                              Colors.white,
                                            ],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          ),
                                        ),
                                        padding: const EdgeInsets.all(10),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '#${upcomingIndex + 1}',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.blue.shade400,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              upcomingQuestion.question,
                                              maxLines: 3,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w500,
                                                color: Colors.black87,
                                                height: 1.3,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              upcomingQuestion.answer,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: Colors.green.shade700,
                                                height: 1.3,
                                                fontStyle: FontStyle.italic,
                                              ),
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

                    // Navigation + quick navigation on one line
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: currentQuestionIndex > 0
                                  ? _prevQuestion
                                  : null,
                              icon: const Icon(Icons.arrow_back),
                              label: const Text('Previous'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.orange,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                disabledBackgroundColor: Colors.grey.shade300,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 120,
                            child: TextButton.icon(
                              onPressed: () => _showQuestionList(context),
                              icon: const Icon(Icons.list),
                              label: const Text('All Questions'),
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.blue,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed:
                                  currentQuestionIndex <
                                      filteredQuestions.length - 1
                                  ? _nextQuestion
                                  : null,
                              icon: const Icon(Icons.arrow_forward),
                              label: const Text('Next'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                disabledBackgroundColor: Colors.grey.shade300,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildMCQOptions(QuizQuestion question) {
    const optionLabels = ['A', 'B', 'C', 'D', 'E', 'F'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Select Option:',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.blue.shade700,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: List.generate(question.options.length, (index) {
            final option = question.options[index];
            final label = index < optionLabels.length
                ? optionLabels[index]
                : '${index + 1}';
            final isSelected = selectedOption == option;
            final isCorrect = option == question.answer;

            Color backgroundColor;
            Color borderColor;
            Color textColor;

            if (isAnswerRevealed) {
              if (isCorrect) {
                backgroundColor = Colors.green.shade100;
                borderColor = Colors.green;
                textColor = Colors.green.shade800;
              } else if (isSelected && !isCorrect) {
                backgroundColor = Colors.red.shade100;
                borderColor = Colors.red;
                textColor = Colors.red.shade800;
              } else {
                backgroundColor = Colors.grey.shade100;
                borderColor = Colors.grey.shade300;
                textColor = Colors.grey.shade700;
              }
            } else {
              backgroundColor = isSelected
                  ? Colors.blue.shade100
                  : Colors.white;
              borderColor = isSelected ? Colors.blue : Colors.grey.shade300;
              textColor = Colors.black87;
            }

            return SizedBox(
              width: (MediaQuery.of(context).size.width - 50) / 2,
              child: InkWell(
                onTap: isAnswerRevealed ? null : () => _selectOption(option),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: backgroundColor,
                    border: Border.all(color: borderColor, width: 2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: borderColor,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            label,
                            style: TextStyle(
                              fontSize: 13,
                              color: isAnswerRevealed && isCorrect
                                  ? Colors.white
                                  : (isSelected ? Colors.white : textColor),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        option,
                        style: TextStyle(
                          fontSize: 14,
                          color: textColor,
                          fontWeight: isCorrect && isAnswerRevealed
                              ? FontWeight.bold
                              : FontWeight.normal,
                          height: 1.2,
                        ),
                        maxLines: 5,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (isAnswerRevealed && isCorrect) ...[
                        const SizedBox(height: 4),
                        const Icon(
                          Icons.check_circle,
                          color: Colors.green,
                          size: 20,
                        ),
                      ],
                      if (isAnswerRevealed && isSelected && !isCorrect) ...[
                        const SizedBox(height: 4),
                        const Icon(Icons.cancel, color: Colors.red, size: 20),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  void _showQuestionList(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Scaffold(
          appBar: AppBar(
            title: const Text('All Questions'),
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
            elevation: 0,
            automaticallyImplyLeading: false,
          ),
          body: _buildGroupedQuestionList(scrollController),
        ),
      ),
    );
  }

  Widget _buildGroupedQuestionList(ScrollController scrollController) {
    // Group questions if filter is 'all', otherwise use flat list
    if (complexityFilter == 'all') {
      // First group by sheet, then by group number within each sheet
      Map<String, Map<int, List<int>>> sheetGroupedIndices =
          {}; // sheet -> (group -> list of indices)

      for (int i = 0; i < filteredQuestions.length; i++) {
        final question = filteredQuestions[i];
        final sheetName = question.sheet;
        final groupNum = question.group;

        if (!sheetGroupedIndices.containsKey(sheetName)) {
          sheetGroupedIndices[sheetName] = {};
        }
        if (!sheetGroupedIndices[sheetName]!.containsKey(groupNum)) {
          sheetGroupedIndices[sheetName]![groupNum] = [];
        }
        sheetGroupedIndices[sheetName]![groupNum]!.add(i);
      }

      // Sort sheets: 'Current' first, then others
      var sortedSheets = sheetGroupedIndices.keys.toList();
      sortedSheets.sort((a, b) {
        if (a == 'Current') return -1;
        if (b == 'Current') return 1;
        return a.compareTo(b);
      });

      // Build a flat list of items: sheet headers, group headers, and question indices
      List<dynamic> items = [];
      for (var sheetName in sortedSheets) {
        items.add({'type': 'sheet_header', 'sheetName': sheetName});

        // Sort groups within sheet
        var sortedGroups = sheetGroupedIndices[sheetName]!.keys.toList()
          ..sort();
        for (var groupNumber in sortedGroups) {
          items.add({'type': 'group_header', 'groupNumber': groupNumber});
          for (var qIndex in sheetGroupedIndices[sheetName]![groupNumber]!) {
            items.add({'type': 'question', 'questionIndex': qIndex});
          }
        }
      }

      return ListView.builder(
        controller: scrollController,
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];

          if (item['type'] == 'sheet_header') {
            return Container(
              margin: const EdgeInsets.fromLTRB(12, 20, 12, 12),
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                border: Border(
                  left: BorderSide(color: Colors.blue.shade700, width: 4),
                  bottom: BorderSide(color: Colors.blue.shade300, width: 2),
                ),
              ),
              child: Text(
                item['sheetName'],
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade700,
                  letterSpacing: 0.5,
                ),
              ),
            );
          } else if (item['type'] == 'group_header') {
            return InkWell(
              onTap: () => _filterByGroup(item['groupNumber']),
              child: Container(
                margin: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                decoration: BoxDecoration(
                  color: Colors.blue.shade100,
                  border: Border(
                    bottom: BorderSide(color: Colors.blue.shade300, width: 1.5),
                  ),
                ),
                child: Row(
                  children: [
                    Text(
                      'Group ${item['groupNumber']}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.blue.shade700,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.arrow_forward,
                      color: Colors.blue.shade700,
                      size: 18,
                    ),
                  ],
                ),
              ),
            );
          } else {
            final qIndex = item['questionIndex'] as int;
            if (qIndex >= filteredQuestions.length) {
              return const SizedBox.shrink();
            }
            final question = filteredQuestions[qIndex];

            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(
                    color: qIndex == currentQuestionIndex
                        ? Colors.blue
                        : Colors.grey.shade300,
                    width: qIndex == currentQuestionIndex ? 2 : 1,
                  ),
                ),
                child: InkWell(
                  onTap: () => _jumpToQuestion(qIndex),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: qIndex == currentQuestionIndex
                                    ? Colors.blue
                                    : Colors.blue.shade100,
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  '${qIndex + 1}',
                                  style: TextStyle(
                                    color: qIndex == currentQuestionIndex
                                        ? Colors.white
                                        : Colors.blue.shade700,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                question.question,
                                style: TextStyle(
                                  fontWeight: qIndex == currentQuestionIndex
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  fontSize: 14,
                                  height: 1.3,
                                ),
                                maxLines: 4,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }
        },
      );
    } else {
      // Flat list for Easy/Hard filters
      return ListView.builder(
        controller: scrollController,
        itemCount: filteredQuestions.length,
        itemBuilder: (context, index) {
          if (index >= filteredQuestions.length) {
            return const SizedBox.shrink(); // Safety check
          }
          final question = filteredQuestions[index];

          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(
                  color: index == currentQuestionIndex
                      ? Colors.blue
                      : Colors.grey.shade300,
                  width: index == currentQuestionIndex ? 2 : 1,
                ),
              ),
              child: InkWell(
                onTap: () => _jumpToQuestion(index),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: index == currentQuestionIndex
                                  ? Colors.blue
                                  : Colors.blue.shade100,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                '${index + 1}',
                                style: TextStyle(
                                  color: index == currentQuestionIndex
                                      ? Colors.white
                                      : Colors.blue.shade700,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              question.question,
                              style: TextStyle(
                                fontWeight: index == currentQuestionIndex
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                fontSize: 14,
                                height: 1.3,
                              ),
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Answer: ${question.answer}',
                        style: TextStyle(
                          color: Colors.green.shade700,
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.bold,
                          height: 1.3,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    }
  }
}
