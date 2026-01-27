class DoubtResponse {
  final String answer;
  final List<String>? steps;
  final double? confidence;

  DoubtResponse({
    required this.answer,
    this.steps,
    this.confidence,
  });

  factory DoubtResponse.fromJson(Map<String, dynamic> json) {
    return DoubtResponse(
      answer: json['answer'] ?? '',
      steps: json['steps'] != null
          ? List<String>.from(json['steps'])
          : null,
      confidence: json['confidence'] != null
          ? (json['confidence'] as num).toDouble()
          : null,
    );
  }
}
