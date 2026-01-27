from django.db.models import Avg, Sum, Count
from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.authentication import TokenAuthentication
from datetime import datetime
import statistics

from courses.models import (
    QuizSubmission, QuizQuestion, Lesson, Module,
    LessonProgress, Enrollment
)

from analytics.ml.predictor import predict_relevance
from analytics.ml.difficulty_engine import predict_difficulty


class StudentAnalyticsView(APIView):
    authentication_classes = [TokenAuthentication]
    permission_classes = [IsAuthenticated]

    def get(self, request):
        user = request.user
        submissions = QuizSubmission.objects.filter(
            student=user
        ).select_related('quiz', 'quiz__module')

        if not submissions.exists():
            return Response({
                'total_quizzes_taken': 0,
                'overall_average_score': 0.0,
                'total_time_spent': 0,
                'topic_performances': [],
                'weak_areas': [],
                'learning_pattern': {
                    'preferred_time_of_day': 'Not determined',
                    'average_session_duration': 0.0,
                    'sessions_per_week': 0,
                    'learning_pace': 'Not determined'
                },
                'recent_quizzes': []
            })

        # Basic stats
        total_quizzes = submissions.count()
        overall_avg = submissions.aggregate(Avg('score'))['score__avg'] or 0
        total_time = submissions.aggregate(Sum('time_taken_minutes'))['time_taken_minutes__sum'] or 0

        # Topic Performance
        topic_stats = {}
        for sub in submissions:
            topic = sub.quiz.module.title if sub.quiz.module else "General"
            module_id = sub.quiz.module.id if sub.quiz.module else 0

            topic_stats.setdefault(topic, {
                'scores': [],
                'attempts': 0,
                'time': 0,
                'module_id': module_id
            })

            topic_stats[topic]['scores'].append(sub.score)
            topic_stats[topic]['attempts'] += 1
            topic_stats[topic]['time'] += sub.time_taken_minutes or 0

        topic_performances = []
        weak_areas = []

        for topic, data in topic_stats.items():
            avg_score = statistics.mean(data['scores'])
            difficulty = predict_difficulty(avg_score)

            item = {
                'topic_id': data['module_id'],
                'topic_name': topic,
                'average_score': round(avg_score, 2),
                'total_attempts': data['attempts'],
                'total_time_spent': data['time'],
                'difficulty_level': difficulty
            }

            topic_performances.append(item)
            if avg_score < 60:
                weak_areas.append(item)

        # Learning Pattern
        hours = {'Morning': 0, 'Afternoon': 0, 'Evening': 0, 'Night': 0}
        for s in submissions:
            h = s.submitted_at.hour
            if 6 <= h < 12:
                hours['Morning'] += 1
            elif 12 <= h < 17:
                hours['Afternoon'] += 1
            elif 17 <= h < 21:
                hours['Evening'] += 1
            else:
                hours['Night'] += 1

        preferred_time = max(hours, key=hours.get) if hours else 'Not determined'
        avg_duration = total_time / total_quizzes if total_quizzes else 0
        
        first = submissions.order_by('submitted_at').first()
        days = max((datetime.now().date() - first.submitted_at.date()).days, 1) if first else 1
        sessions_per_week = int((total_quizzes / days) * 7)
        
        pace = 'Fast' if sessions_per_week >= 5 else 'Moderate' if sessions_per_week >= 3 else 'Slow'

        # Recent Quizzes
        recent_quizzes = []
        for sub in submissions.order_by('-submitted_at')[:10]:
            q_count = QuizQuestion.objects.filter(quiz=sub.quiz).count()
            correct = int((sub.score / 100) * q_count) if q_count else 0

            recent_quizzes.append({
                'quiz_id': sub.quiz.id,
                'quiz_title': sub.quiz.title,
                'topic_name': sub.quiz.module.title if sub.quiz.module else 'General',
                'score': correct,
                'total_questions': q_count,
                'percentage': sub.score,
                'time_spent_minutes': sub.time_taken_minutes or 0,
                'completed_at': sub.submitted_at.isoformat()
            })

        return Response({
            'total_quizzes_taken': total_quizzes,
            'overall_average_score': round(overall_avg, 2),
            'total_time_spent': total_time,
            'topic_performances': topic_performances,
            'weak_areas': weak_areas,
            'learning_pattern': {
                'preferred_time_of_day': preferred_time,
                'average_session_duration': round(avg_duration, 1),
                'sessions_per_week': sessions_per_week,
                'learning_pace': pace
            },
            'recent_quizzes': recent_quizzes
        })


class RecommendationView(APIView):
    """ML-powered personalized recommendations"""
    authentication_classes = [TokenAuthentication]
    permission_classes = [IsAuthenticated]

    def get(self, request):
        user = request.user
        submissions = QuizSubmission.objects.filter(student=user)

        if not submissions.exists():
            return Response(self._beginner_recommendations(user))

        # Analyze topics
        topic_data = {}
        for sub in submissions.select_related('quiz__module'):
            if not sub.quiz.module:
                continue
            
            module_id = sub.quiz.module.id
            topic_name = sub.quiz.module.title
            
            topic_data.setdefault(module_id, {
                'name': topic_name,
                'scores': [],
                'times': [],
                'attempts': 0
            })
            
            topic_data[module_id]['scores'].append(sub.score)
            topic_data[module_id]['times'].append(sub.time_taken_minutes or 0)
            topic_data[module_id]['attempts'] += 1

        # Find weak topics
        weak_topics = []
        for module_id, data in topic_data.items():
            avg_score = statistics.mean(data['scores'])
            if avg_score < 70:
                weak_topics.append({
                    'module_id': module_id,
                    'name': data['name'],
                    'avg_score': avg_score,
                    'avg_time': statistics.mean(data['times']) if data['times'] else 0,
                    'attempts': data['attempts']
                })
        
        weak_topics.sort(key=lambda x: x['avg_score'])  # Worst first

        # Get recommendations
        recommendations = []
        completed_lessons = set(LessonProgress.objects.filter(
            student=user,
            completed=True
        ).values_list('lesson_id', flat=True))

        for wt in weak_topics[:5]:  # Top 5 weak areas
            module = Module.objects.filter(id=wt['module_id']).first()
            if not module:
                continue

            # Get incomplete lessons
            lessons = Lesson.objects.filter(
                module=module
            ).exclude(id__in=completed_lessons)[:5]

            for lesson in lessons:
                # Check if completed
                completion_rate = 1 if lesson.id in completed_lessons else 0
                
                # ML prediction
                relevance = predict_relevance(
                    avg_score=wt['avg_score'],
                    completion_rate=completion_rate,
                    avg_time=wt['avg_time'],
                    attempts=wt['attempts']
                )
                
                difficulty = predict_difficulty(wt['avg_score'])

                recommendations.append({
                    'lesson_id': lesson.id,
                    'lesson_title': lesson.title,
                    'course_title': module.course.title,
                    'topic_name': wt['name'],
                    'difficulty_level': difficulty,
                    'estimated_duration': lesson.duration_minutes or 30,
                    'relevance_score': relevance,
                    'recommendation_reason': (
                        f"Your average score in {wt['name']} is {wt['avg_score']:.1f}%. "
                        f"This {difficulty} lesson will help you improve!"
                    )
                })

        # Sort by relevance
        recommendations.sort(key=lambda x: x['relevance_score'], reverse=True)
        
        return Response(recommendations[:10])

    def _beginner_recommendations(self, user):
        """Recommendations for new users"""
        data = []
        enrollments = Enrollment.objects.filter(student=user)[:3]

        for e in enrollments:
            lessons = Lesson.objects.filter(
                module__course=e.course
            ).order_by('module__order', 'order')[:3]

            for l in lessons:
                data.append({
                    'lesson_id': l.id,
                    'lesson_title': l.title,
                    'course_title': e.course.title,
                    'topic_name': l.module.title if l.module else 'Introduction',
                    'difficulty_level': 'easy',
                    'estimated_duration': l.duration_minutes or 30,
                    'relevance_score': 0.8,
                    'recommendation_reason': f'Start your learning journey in {e.course.title}'
                })

        return data[:10]


class TrackQuizAttemptView(APIView):
    """Track quiz attempts"""
    authentication_classes = [TokenAuthentication]
    permission_classes = [IsAuthenticated]

    def post(self, request):
        try:
            quiz_id = request.data.get('quiz_id')
            score = request.data.get('score')
            total_questions = request.data.get('total_questions')
            time_spent = request.data.get('time_spent_minutes', 0)

            percentage = (score / total_questions * 100) if total_questions > 0 else 0
            difficulty = predict_difficulty(percentage)

            return Response({
                'status': 'success',
                'message': 'Quiz attempt tracked',
                'quiz_id': quiz_id,
                'score': score,
                'total_questions': total_questions,
                'percentage': round(percentage, 2),
                'recommended_difficulty': difficulty
            }, status=status.HTTP_201_CREATED)

        except Exception as e:
            return Response({
                'error': str(e)
            }, status=status.HTTP_400_BAD_REQUEST)