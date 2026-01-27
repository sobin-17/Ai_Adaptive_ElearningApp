import 'package:flutter/material.dart';
import '../../services/ai_doubt_service.dart';
import '../../models/doubt_response.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;


class DoubtSolverScreen extends StatefulWidget {
  const DoubtSolverScreen({Key? key}) : super(key: key);

  @override
  State<DoubtSolverScreen> createState() => _DoubtSolverScreenState();
}

class _DoubtSolverScreenState extends State<DoubtSolverScreen> {
  final TextEditingController _questionController = TextEditingController();
  final List<Map<String, dynamic>> _doubts = [];
  bool _isLoading = false;

  late stt.SpeechToText _speech;
  bool _isListening = false;


  void _submitDoubt() async {
  if (_questionController.text.trim().isEmpty) return;

  final question = _questionController.text.trim();

  setState(() => _isLoading = true);

  try {
    final response = await AiDoubtService.askDoubt(question);

    setState(() {
      _doubts.insert(0, {
        'question': question,
        'answer': response.answer,
        'steps': response.steps,
        'confidence': response.confidence,
        'timestamp': DateTime.now(),
      });
      _questionController.clear();
    });
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(e.toString())),
    );
  } finally {
    setState(() => _isLoading = false);
  }
}
       

  Future<void> _startListening() async {
  final available = await _speech.initialize(
    onStatus: (status) {
      if (status == 'done') {
        setState(() => _isListening = false);
      }
    },
    onError: (error) {
      setState(() => _isListening = false);
    },
  );

  if (available) {
    setState(() => _isListening = true);
    _speech.listen(
      onResult: (result) {
        setState(() {
          _questionController.text = result.recognizedWords;
        });
      },
    );
  }
}

void _stopListening() {
  _speech.stop();
  setState(() => _isListening = false);
}
     


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Doubt Solver'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.1),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(20),
              ),
            ),
            child: Column(
              children: [
                const Text(
                  'Ask your doubt',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _questionController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'Type or speak your question...',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isLoading ? null : _submitDoubt,
                        icon: _isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.send),
                        label: Text(_isLoading ? 'Processing...' : 'Ask AI'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
  onPressed: _isListening ? _stopListening : _startListening,
  icon: Icon(_isListening ? Icons.mic_off : Icons.mic),
  style: IconButton.styleFrom(
    backgroundColor: _isListening ? Colors.red : Colors.blue,
    foregroundColor: Colors.white,
    padding: const EdgeInsets.all(12),
  ),
),

                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: _doubts.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.help_outline, size: 80, color: Colors.grey[300]),
                        const SizedBox(height: 16),
                        Text(
                          'No doubts yet',
                          style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Ask your first question above',
                          style: TextStyle(color: Colors.grey[500]),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _doubts.length,
                    itemBuilder: (context, index) {
                      final doubt = _doubts[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.question_answer, color: Colors.blue),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      doubt['question'],
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 24),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(Icons.psychology, color: Colors.green),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    const Text(
      'AI Answer',
      style: TextStyle(
        fontWeight: FontWeight.bold,
        color: Colors.green,
      ),
    ),
    const SizedBox(height: 8),

    /// Answer
    Text(
      doubt['answer'] ?? '',
      style: const TextStyle(color: Colors.grey),
    ),

    /// Steps
    if (doubt['steps'] != null && doubt['steps'] is List)
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Steps:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            ...List.from(doubt['steps']).map(
              (step) => Text("• $step"),
            ),
          ],
        ),
      ),

    /// Confidence
    if (doubt['confidence'] != null)
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          "Confidence: ${((doubt['confidence'] as num) * 100).toStringAsFixed(0)}%",
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
      ),
  ],
                                    ),
                                  
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    _formatTime(doubt['timestamp']),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[500],
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.thumb_up_outlined, size: 20),
                                        onPressed: () {},
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.thumb_down_outlined, size: 20),
                                        onPressed: () {},
                                      ),
                                    ],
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
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
void dispose() {
  _questionController.dispose();
  super.dispose();
}

@override
void initState() {
  super.initState();
  _speech = stt.SpeechToText();
}


}
