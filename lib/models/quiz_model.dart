class QuizQuestion {
  final int id;
  final String category;
  final String question;
  final String answer;
  final List<String>
  options; // Empty if not MCQ, contains shuffled options if MCQ
  final bool isMultipleChoice;
  final String complexity; // 'Easy', 'Hard', or empty (means 'Normal')
  final int group; // 1, 2, 3, 4, 5
  final String sheet; // 'Current' or 'Main Archive'

  QuizQuestion({
    required this.id,
    required this.category,
    required this.question,
    required this.answer,
    this.options = const [],
    this.isMultipleChoice = false,
    this.complexity = '',
    this.group = 0,
    this.sheet = 'Current',
  });

  /// Get display complexity with fallback to 'Normal'
  String getComplexityDisplay() {
    return complexity.isEmpty ? 'Normal' : complexity;
  }
}
