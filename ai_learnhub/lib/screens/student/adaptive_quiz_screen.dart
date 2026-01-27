import 'package:flutter/material.dart';

class AdaptiveQuizScreen extends StatefulWidget {
  const AdaptiveQuizScreen({Key? key}) : super(key: key);

  @override
  State<AdaptiveQuizScreen> createState() => _AdaptiveQuizScreenState();
}

class _AdaptiveQuizScreenState extends State<AdaptiveQuizScreen> {
  int _currentQuestion = 0;
  int _selectedOption = -1;
  final int _totalQuestions = 10;

  final List<Map<String, dynamic>> _questions = [
    {
      'question': 'What is the derivative of x²?',
      'options': ['2x', 'x', '2', 'x²'],
      'correct': 0,
    },
    {
      'question': 'What is the limit of 1/x as x approaches infinity?',
      'options': ['0', '1', 'Infinity', 'Does not exist'],
      'correct': 0,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Adaptive Quiz'),
        actions: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: Text(
                '${_currentQuestion + 1}/$_totalQuestions',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LinearProgressIndicator(
              value: (_currentQuestion + 1) / _totalQuestions,
              minHeight: 8,
            ),
            const SizedBox(height: 30),
            Text(
              'Question ${_currentQuestion + 1}',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
            const SizedBox(height: 12),
            Text(
              _questions[_currentQuestion % _questions.length]['question'],
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 30),
            Expanded(
              child: ListView.builder(
                itemCount: _questions[_currentQuestion % _questions.length]['options'].length,
                itemBuilder: (context, index) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    color: _selectedOption == index
                        ? Colors.blue.withOpacity(0.1)
                        : null,
                    child: InkWell(
                      onTap: () => setState(() => _selectedOption = index),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _selectedOption == index
                                      ? Colors.blue
                                      : Colors.grey,
                                  width: 2,
                                ),
                                color: _selectedOption == index
                                    ? Colors.blue
                                    : Colors.transparent,
                              ),
                              child: _selectedOption == index
                                  ? const Icon(Icons.check, size: 18, color: Colors.white)
                                  : null,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                _questions[_currentQuestion % _questions.length]['options'][index],
                                style: const TextStyle(fontSize: 16),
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
            ElevatedButton(
              onPressed: _selectedOption >= 0
                  ? () {
                      if (_currentQuestion < _totalQuestions - 1) {
                        setState(() {
                          _currentQuestion++;
                          _selectedOption = -1;
                        });
                      } else {
                        // Quiz completed
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Quiz Completed!'),
                            content: const Text('You have finished the quiz.'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('OK'),
                              ),
                            ],
                          ),
                        );
                      }
                    }
                  : null,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
              ),
              child: Text(_currentQuestion < _totalQuestions - 1 ? 'Next' : 'Submit'),
            ),
          ],
        ),
      ),
    );
  }
}
