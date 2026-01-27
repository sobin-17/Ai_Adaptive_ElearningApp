from django.urls import path
from .views import (
    StudentAnalyticsView,
    RecommendationView,
    TrackQuizAttemptView,  # Optional
)

urlpatterns = [
    # Main analytics endpoint
    path('student/analytics/', StudentAnalyticsView.as_view(), name='student-analytics'),
    
    # Recommendations endpoint
    path('student/recommendations/', RecommendationView.as_view(), name='student-recommendations'),
    
    # Optional: Separate tracking (only if using QuizAttempt model)
    path('student/analytics/track-quiz/', TrackQuizAttemptView.as_view(), name='track-quiz'),
]