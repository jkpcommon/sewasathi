import 'package:flutter/material.dart';
import '../services/ask_question_service.dart';

class AskScreen extends StatefulWidget {
  const AskScreen({super.key});

  @override
  State<AskScreen> createState() => _AskScreenState();
}

class _AskScreenState extends State<AskScreen> {
  final TextEditingController _questionController = TextEditingController();

  String _answer = '';
  bool _loading = false;
  List<String> _sources = [];

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  Future<void> _getAnswer() async {
    final question = _questionController.text.trim();
    if (question.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please enter a question')));
      return;
    }

    // Hide keyboard
    FocusScope.of(context).unfocus();

    setState(() {
      _loading = true;
      _answer = '';
      _sources = [];
    });

    // Call backend RAG API
    final result = await AskQuestionService.askQuestion(question);

    if (mounted) {
      setState(() {
        _loading = false;
        if (result['success']) {
          _answer = result['answer'] ?? 'No answer generated';
          _sources = List<String>.from(result['sources'] ?? []);
        } else {
          _answer = 'Error: ${result['error'] ?? 'Unknown error'}';
          _sources = [];
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ask about Maharaj Ji'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Input Box
            TextField(
              controller: _questionController,
              decoration: InputDecoration(
                labelText: 'Ask a question...',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => _questionController.clear(),
                ),
              ),
              onSubmitted: (_) => _getAnswer(),
            ),
            const SizedBox(height: 16),

            // Action Button
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: _loading ? null : _getAnswer,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.purple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child:
                    _loading
                        ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                        : const Text(
                          'Ask Maharaj Ji AI',
                          style: TextStyle(fontSize: 16),
                        ),
              ),
            ),
            const SizedBox(height: 24),

            // Output Box with Answer and Sources
            Expanded(
              child: Column(
                children: [
                  // Answer Box
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child:
                          _loading
                              ? const Center(
                                child: CircularProgressIndicator(
                                  color: Colors.purple,
                                ),
                              )
                              : SingleChildScrollView(
                                child: SelectableText(
                                  _answer.isEmpty
                                      ? 'Ask a question to get an answer.'
                                      : _answer,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Sources
                  if (_sources.isNotEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Sources:',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ..._sources.map(
                            (source) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: GestureDetector(
                                onTap: () {
                                  // Open link (optional)
                                },
                                child: Text(
                                  '• $source',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.blue,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),
                        ],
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
}
