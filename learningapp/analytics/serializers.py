from rest_framework import serializers
from .models import QuizAttempt, Lesson


class QuizAttemptSerializer(serializers.ModelSerializer):
    quiz_title = serializers.CharField(source='quiz.title', read_only=True)
    topic_name = serializers.CharField(source='quiz.topic.name', read_only=True)

    class Meta:
        model = QuizAttempt
        fields = [
            'id', 'quiz_id', 'quiz_title',
            'score', 'total_questions',
            'time_spent_minutes', 'completed_at',
            'topic_name'
        ]


class LessonRecommendationSerializer(serializers.ModelSerializer):
    topic_name = serializers.CharField(source='topic.name')

    class Meta:
        model = Lesson
        fields = [
            'id', 'title', 'course_title',
            'topic_name', 'difficulty_level',
            'estimated_duration'
        ]
