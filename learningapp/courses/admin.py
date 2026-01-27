from django.contrib import admin
from .models import (
    Course, Module, Lesson, LessonProgress, 
    Enrollment, Quiz, QuizQuestion, QuizSubmission, 
    QuizAnswer, Question
)

@admin.register(Course)
class CourseAdmin(admin.ModelAdmin):
    list_display = ['title', 'instructor', 'created_at', 'is_active']
    list_filter = ['is_active', 'created_at']
    search_fields = ['title', 'instructor__email']

@admin.register(Module)
class ModuleAdmin(admin.ModelAdmin):
    list_display = ['title', 'course', 'order', 'created_at']
    list_filter = ['course', 'created_at']
    search_fields = ['title', 'course__title']

@admin.register(Lesson)
class LessonAdmin(admin.ModelAdmin):
    list_display = ['title', 'module', 'order', 'duration_minutes', 'created_at']
    list_filter = ['module__course', 'created_at']
    search_fields = ['title', 'module__title']

@admin.register(LessonProgress)
class LessonProgressAdmin(admin.ModelAdmin):
    list_display = ['student', 'lesson', 'completed', 'time_spent_minutes', 'last_accessed']
    list_filter = ['completed', 'last_accessed']
    search_fields = ['student__email', 'lesson__title']

@admin.register(Enrollment)
class EnrollmentAdmin(admin.ModelAdmin):
    list_display = ['student', 'course', 'enrolled_at', 'progress', 'completed']
    list_filter = ['completed', 'enrolled_at']
    search_fields = ['student__email', 'course__title']

@admin.register(Quiz)
class QuizAdmin(admin.ModelAdmin):
    list_display = ['title', 'course', 'duration_minutes', 'passing_score', 'is_active']
    list_filter = ['is_active', 'created_at']
    search_fields = ['title', 'course__title']

@admin.register(QuizQuestion)
class QuizQuestionAdmin(admin.ModelAdmin):
    list_display = ['quiz', 'question_text', 'correct_answer', 'difficulty', 'marks', 'order']
    list_filter = ['difficulty', 'quiz']
    search_fields = ['question_text', 'quiz__title']

@admin.register(QuizSubmission)
class QuizSubmissionAdmin(admin.ModelAdmin):
    list_display = ['student', 'quiz', 'score', 'total_marks', 'passed', 'submitted_at']
    list_filter = ['passed', 'submitted_at']
    search_fields = ['student__email', 'quiz__title']

@admin.register(QuizAnswer)
class QuizAnswerAdmin(admin.ModelAdmin):
    list_display = ['submission', 'question', 'selected_answer', 'is_correct', 'marks_obtained']
    list_filter = ['is_correct']
    search_fields = ['submission__student__email']

@admin.register(Question)
class QuestionAdmin(admin.ModelAdmin):
    list_display = ['title', 'student', 'course', 'is_answered', 'created_at']
    list_filter = ['is_answered', 'created_at']
    search_fields = ['title', 'student__email', 'course__title']