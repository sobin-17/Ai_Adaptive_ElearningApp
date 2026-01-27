from django.urls import path
from .views import (
    InstructorStatsView,
    InstructorActivityView,
    instructor_courses_view,
    course_modules_view,
    module_lessons_view,
    course_quizzes_view,
    add_quiz_question,
    quiz_detail_view,
    delete_question_view,
    quiz_submission_view,
    student_activity_view,
    student_stats_view,
    upload_video,

    student_courses_view,
    enroll_course,
    course_detail_view,
    lesson_progress_view,
    student_quiz_view,
    submit_quiz,
    quiz_history_view,
    student_weak_topics_view,
    generate_adaptive_quiz,
)

from analytics.views import StudentAnalyticsView, RecommendationView
from . import views


urlpatterns = [

    # ================= INSTRUCTOR =================
    path('instructor/stats/', InstructorStatsView.as_view()),
    path('instructor/activity/', InstructorActivityView.as_view()),
    path('instructor/courses/', instructor_courses_view),
    path('instructor/courses/<int:course_id>/modules/', course_modules_view),
    path('instructor/modules/<int:module_id>/lessons/', module_lessons_view),
    path('instructor/courses/<int:course_id>/quizzes/', course_quizzes_view),
    path('instructor/quizzes/<int:quiz_id>/', quiz_detail_view),
    path('instructor/quizzes/<int:quiz_id>/questions/', add_quiz_question),
    path('instructor/questions/<int:question_id>/', delete_question_view),
    path('instructor/upload-video/', upload_video),

    # ================= STUDENT =================
    path('student/courses/', student_courses_view),
    path('student/courses/<int:course_id>/enroll/', enroll_course),
    path('student/courses/<int:course_id>/', course_detail_view),
    path('student/lessons/<int:lesson_id>/progress/', lesson_progress_view),
    path('student/quizzes/<int:quiz_id>/', student_quiz_view),
    path('student/quizzes/<int:quiz_id>/submit/', submit_quiz),
    path('student/quiz-history/', quiz_history_view),
    path('student/activity/', student_activity_view),
    path('student/stats/', student_stats_view, name='student-stats'),



    # ✅ ADAPTIVE LEARNING
    path('student/weak-topics/', student_weak_topics_view),
    path('student/generate-adaptive-quiz/', generate_adaptive_quiz),

    # ================= ANALYTICS =================
    path('student/analytics/', StudentAnalyticsView.as_view()),
    path('student/recommendations/', RecommendationView.as_view()),
    path(
    'student/quizzes/<int:quiz_id>/submission/',
    quiz_submission_view,
    name='quiz-submission'
),

]
