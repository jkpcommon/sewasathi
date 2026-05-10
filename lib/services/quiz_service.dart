import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../models/quiz_model.dart';

class QuizService {
  static const String _currentSheetUrl =
      'https://docs.google.com/spreadsheets/d/e/2PACX-1vQ1pQSLt3z2xJz4ez4OP7qgQu5PsHlQ1PUUOccmzzFRj4sG_TtpxbaMZr-Lvvk8VyTs4AYxJbrKDQq1/pub?output=csv&gid=0';
  static const String _archiveSheetUrl =
      'https://docs.google.com/spreadsheets/d/e/2PACX-1vQ1pQSLt3z2xJz4ez4OP7qgQu5PsHlQ1PUUOccmzzFRj4sG_TtpxbaMZr-Lvvk8VyTs4AYxJbrKDQq1/pub?output=csv&gid=2055352099';

  /// Load quiz questions from both sheets (Current first, then Main Archive)
  static Future<List<QuizQuestion>> loadQuizFromOnline() async {
    final allQuestions = <QuizQuestion>[];
    int questionId = 0;

    // Load Current sheet first
    try {
      final currentResponse = await http.get(Uri.parse(_currentSheetUrl));
      if (currentResponse.statusCode == 200) {
        final csvContent = utf8.decode(currentResponse.bodyBytes);
        final currentQuestions = _parseCSV(csvContent, questionId, 'Current');
        allQuestions.addAll(currentQuestions);
        print(
          '✅ Quiz Service: Loaded ${currentQuestions.length} questions from "Current" sheet',
        );
        questionId += currentQuestions.length;
      }
    } catch (e) {
      print('❌ Error loading Current sheet: $e');
    }

    // Load Main Archive sheet
    try {
      final archiveResponse = await http.get(Uri.parse(_archiveSheetUrl));
      if (archiveResponse.statusCode == 200) {
        final archiveCsvContent = utf8.decode(archiveResponse.bodyBytes);
        final archiveQuestions = _parseCSV(
          archiveCsvContent,
          questionId,
          'Main Archive',
        );
        allQuestions.addAll(archiveQuestions);
        print(
          '✅ Quiz Service: Loaded ${archiveQuestions.length} questions from "Main Archive" sheet',
        );
      }
    } catch (e) {
      print('❌ Error loading Archive sheet: $e');
    }

    print('✅ Quiz Service: Total questions loaded: ${allQuestions.length}');
    return allQuestions;
  }

  /// Parse CSV content from Google Sheets
  /// Format: Column A=SN, B=Question, C=Answer (correct), D/E/F=Wrong options, G=Complexity, H=Group
  static List<QuizQuestion> _parseCSV(
    String csvContent,
    int startId,
    String sheetName,
  ) {
    final questions = <QuizQuestion>[];
    final lines = csvContent.split('\n');
    int currentId = startId;

    // Skip header row
    for (int i = 1; i < lines.length; i++) {
      final line = lines[i].trim();

      // Skip empty lines
      if (line.isEmpty) continue;

      final parts = _parseCSVLine(line);
      if (parts.length < 3) continue;

      final question = parts[1].trim();
      final correctAnswer = parts[2].trim();

      // Skip only if both question AND answer are completely empty
      if (question.isEmpty || correctAnswer.isEmpty) continue;

      // Parse complexity (column G, index 6) - defaults to empty string for 'Normal'
      final complexity = parts.length > 6 ? parts[6].trim() : '';

      // Parse group (column H, index 7) - defaults to 0 if empty
      int group = 0;
      if (parts.length > 7) {
        final groupStr = parts[7].trim();
        group = int.tryParse(groupStr) ?? 0;
      }

      // Check if columns D, E, F have options (for MCQ)
      final wrongOptions = <String>[];
      for (int col = 3; col <= 5 && col < parts.length; col++) {
        final option = parts[col].trim();
        if (option.isNotEmpty) {
          wrongOptions.add(option);
        }
      }

      // If we have wrong options, create MCQ with shuffled options
      if (wrongOptions.isNotEmpty) {
        final allOptions = [correctAnswer, ...wrongOptions];
        allOptions.shuffle(Random());

        questions.add(
          QuizQuestion(
            id: currentId++,
            category: '',
            question: question,
            answer: correctAnswer,
            options: allOptions,
            isMultipleChoice: true,
            complexity: complexity,
            group: group,
            sheet: sheetName,
          ),
        );
      } else {
        // No options, simple Q&A
        questions.add(
          QuizQuestion(
            id: currentId++,
            category: '',
            question: question,
            answer: correctAnswer,
            options: [],
            isMultipleChoice: false,
            complexity: complexity,
            group: group,
            sheet: sheetName,
          ),
        );
      }
    }

    return questions;
  }

  /// Parse a CSV line handling quoted fields and escaped characters
  static List<String> _parseCSVLine(String line) {
    final result = <String>[];
    var current = StringBuffer();
    var inQuotes = false;

    for (var i = 0; i < line.length; i++) {
      var char = line[i];

      if (char == '"') {
        // Handle escaped quotes (two quotes in a row = one literal quote)
        if (i + 1 < line.length && line[i + 1] == '"') {
          current.write('"');
          i++; // Skip next quote
        } else {
          inQuotes = !inQuotes;
        }
      } else if (char == ',' && !inQuotes) {
        result.add(current.toString());
        current = StringBuffer();
      } else {
        current.write(char);
      }
    }
    result.add(current.toString());

    return result;
  }

  /// Load quiz from local file (fallback)
  static Future<List<QuizQuestion>> loadQuizFromFile() async {
    try {
      final fileContent = await rootBundle.loadString('assets/Quiz_KN.txt');
      final lines = fileContent.split('\n');

      final questions = <QuizQuestion>[];
      int questionId = 0;
      String currentCategory = '';
      String? currentQuestion;
      String? currentAnswer;

      for (int i = 0; i < lines.length; i++) {
        final line = lines[i].trim();

        // Check for category/section
        if (line.startsWith('खंड')) {
          currentCategory = line;
          continue;
        }

        // Check for question
        if (line.startsWith('प्रश्न:')) {
          // If we had a previous question-answer pair, save it
          if (currentQuestion != null && currentAnswer != null) {
            questions.add(
              QuizQuestion(
                id: questionId++,
                category: currentCategory,
                question: currentQuestion.replaceFirst('प्रश्न:', '').trim(),
                answer: currentAnswer.replaceFirst('उत्तर:', '').trim(),
              ),
            );
          }
          currentQuestion = line;
          currentAnswer = null;
          continue;
        }

        // Check for answer
        if (line.startsWith('उत्तर:')) {
          currentAnswer = line;
          continue;
        }

        // Accumulate multi-line questions
        if (currentQuestion != null &&
            line.isNotEmpty &&
            !line.startsWith('प्रश्न:') &&
            !line.startsWith('उत्तर:')) {
          currentQuestion = '$currentQuestion\n$line';
        }

        // Accumulate multi-line answers
        if (currentAnswer != null &&
            line.isNotEmpty &&
            !line.startsWith('प्रश्न:')) {
          currentAnswer = '$currentAnswer\n$line';
        }
      }

      // Add the last question-answer pair
      if (currentQuestion != null && currentAnswer != null) {
        questions.add(
          QuizQuestion(
            id: questionId++,
            category: currentCategory,
            question: currentQuestion.replaceFirst('प्रश्न:', '').trim(),
            answer: currentAnswer.replaceFirst('उत्तर:', '').trim(),
          ),
        );
      }

      return questions;
    } catch (e) {
      print('Error loading quiz from file: $e');
      return [];
    }
  }

  /// Load quiz - tries online first, falls back to local file
  static Future<List<QuizQuestion>> loadQuiz() async {
    // Try loading from online first
    var questions = await loadQuizFromOnline();
    if (questions.isNotEmpty) {
      return questions;
    }

    // Fall back to local file
    return loadQuizFromFile();
  }
}
