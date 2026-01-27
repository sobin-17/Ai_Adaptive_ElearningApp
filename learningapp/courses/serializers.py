from rest_framework import serializers

from .models import (
    Course, Module, Lesson, LessonProgress,
    Quiz, QuizQuestion, QuizSubmission, QuizAnswer,
    Enrollment, Question,StudentTopicPerformance
)
from django.contrib.auth import get_user_model

User = get_user_model()


# ==================== COURSE SERIALIZERS ====================

class CourseSerializer(serializers.ModelSerializer):
    student_count = serializers.IntegerField(read_only=True)
    instructor_name = serializers.CharField(source='instructor.get_full_name', read_only=True)

    class Meta:
        model = Course
        fields = ['id', 'title', 'description', 'instructor_name', 'student_count', 'created_at', 'is_active']


# ==================== MODULE & LESSON SERIALIZERS ====================

class LessonSerializer(serializers.ModelSerializer):
    video_url = serializers.SerializerMethodField()
    has_video = serializers.SerializerMethodField()

    class Meta:
        model = Lesson
        fields = [
            'id',
            'module',
            'title',
            'content',
            'video_url',
            'has_video',
            'duration_minutes',
            'order',
            'created_at'
        ]
        read_only_fields = ['id', 'created_at']

    def get_video_url(self, obj):
        if obj.video:
            request = self.context.get('request')
            if request:
                return request.build_absolute_uri(obj.video.url)
            return obj.video.url
        return None

    def get_has_video(self, obj):
        return bool(obj.video)



class ModuleSerializer(serializers.ModelSerializer):
    lessons = serializers.SerializerMethodField()

    class Meta:
        model = Module
        fields = [
            'id',
            'course',
            'title',
            'description',
            'order',
            'created_at',
            'lessons'
        ]

    def get_lessons(self, obj):
        request = self.context.get('request')

        return LessonSerializer(
            obj.lessons.all(),
            many=True,
            context={'request': request}  # 🔥 THIS LINE FIXES VIDEO
        ).data



class CourseDetailSerializer(serializers.ModelSerializer):
    modules = ModuleSerializer(many=True, read_only=True)
    instructor_name = serializers.CharField(source='instructor.get_full_name', read_only=True)
    total_modules = serializers.SerializerMethodField()
    total_lessons = serializers.SerializerMethodField()
    enrolled_students = serializers.SerializerMethodField()

    class Meta:
        model = Course
        fields = [
            'id', 'title', 'description', 'instructor_name',
            'created_at', 'updated_at', 'is_active',
            'modules', 'total_modules', 'total_lessons', 'enrolled_students'
        ]

    def get_total_modules(self, obj):
        return obj.modules.count()

    def get_total_lessons(self, obj):
        return Lesson.objects.filter(module__course=obj).count()

    def get_enrolled_students(self, obj):
        return obj.enrollments.count()


# ==================== LESSON PROGRESS SERIALIZERS ====================

class LessonProgressSerializer(serializers.ModelSerializer):
    lesson_title = serializers.CharField(source='lesson.title', read_only=True)
    module_title = serializers.CharField(source='lesson.module.title', read_only=True)

    class Meta:
        model = LessonProgress
        fields = [
            'id', 'student', 'lesson', 'lesson_title', 'module_title',
            'completed', 'time_spent_minutes',
            'last_accessed', 'completed_at'
        ]
        read_only_fields = ['id', 'last_accessed']


# ==================== ENROLLMENT SERIALIZERS ====================

class EnrollmentSerializer(serializers.ModelSerializer):
    student_name = serializers.CharField(source='student.get_full_name', read_only=True)
    course_title = serializers.CharField(source='course.title', read_only=True)
    course_description = serializers.CharField(source='course.description', read_only=True)

    class Meta:
        model = Enrollment
        fields = [
            'id', 'student', 'student_name', 'course',
            'course_title', 'course_description', 'enrolled_at', 
            'completed', 'progress'
        ]
        read_only_fields = ['id', 'enrolled_at']


# ==================== QUIZ SERIALIZERS ====================

class QuizQuestionSerializer(serializers.ModelSerializer):
    """Full quiz question with correct answer (for instructors)"""
    class Meta:
        model = QuizQuestion
        fields = [
            'id', 'quiz', 'question_text',
            'option_a', 'option_b', 'option_c', 'option_d',
            'correct_answer', 'marks', 'difficulty',
            'explanation', 'order'
        ]
        read_only_fields = ['id']


class QuizQuestionForStudentSerializer(serializers.ModelSerializer):
    """Quiz questions without correct answer (for students taking quiz)"""
    class Meta:
        model = QuizQuestion
        fields = [
            'id', 'question_text',
            'option_a', 'option_b', 'option_c', 'option_d',
            'marks', 'order'
        ]


class QuizSerializer(serializers.ModelSerializer):
    questions = QuizQuestionSerializer(many=True, read_only=True)
    question_count = serializers.SerializerMethodField()
    course_title = serializers.CharField(source='course.title', read_only=True)
    module_title = serializers.CharField(source='module.title', read_only=True, allow_null=True)

    class Meta:
        model = Quiz
        fields = [
            'id', 'course', 'course_title', 'module', 'module_title',
            'title', 'description', 'duration_minutes', 'passing_score',
            'total_marks', 'created_at', 'is_active',
            'questions', 'question_count'
        ]
        read_only_fields = ['id', 'created_at']

    def get_question_count(self, obj):
        return obj.questions.count()


class QuizForStudentSerializer(serializers.ModelSerializer):
    """Quiz with questions but without answers (for students taking quiz)"""
    questions = QuizQuestionForStudentSerializer(many=True, read_only=True)
    question_count = serializers.SerializerMethodField()
    course_title = serializers.CharField(source='course.title', read_only=True)

    class Meta:
        model = Quiz
        fields = [
            'id', 'title', 'description', 'course_title',
            'duration_minutes', 'passing_score', 'total_marks',
            'questions', 'question_count'
        ]

    def get_question_count(self, obj):
        return obj.questions.count()


# ==================== QUIZ SUBMISSION SERIALIZERS ====================

class QuizAnswerSerializer(serializers.ModelSerializer):
    question_text = serializers.CharField(source='question.question_text', read_only=True)
    correct_answer = serializers.CharField(source='question.correct_answer', read_only=True)

    class Meta:
        model = QuizAnswer
        fields = [
            'id', 'question', 'question_text', 
            'selected_answer', 'correct_answer',
            'is_correct', 'marks_obtained'
        ]
        read_only_fields = ['id']


class QuizSubmissionSerializer(serializers.ModelSerializer):
    quiz_id = serializers.IntegerField(source='quiz.id', read_only=True)  # ✅ ADD
    answers = QuizAnswerSerializer(many=True, read_only=True)
    student_name = serializers.CharField(source='student.get_full_name', read_only=True)
    quiz_title = serializers.CharField(source='quiz.title', read_only=True)
    course_title = serializers.CharField(source='quiz.course.title', read_only=True)

    class Meta:
        model = QuizSubmission
        fields = [
            'id',
            'quiz_id',           # ✅ ADD
            'quiz_title',
            'course_title',
            'student',
            'student_name',
            'score',
            'total_marks',
            'submitted_at',
            'time_taken_minutes',
            'passed',
            'answers'
        ]
        read_only_fields = ['id', 'submitted_at', 'passed']



class QuizSubmissionListSerializer(serializers.ModelSerializer):
    """Simplified version for listing submissions"""
    student_name = serializers.CharField(source='student.get_full_name', read_only=True)
    quiz_title = serializers.CharField(source='quiz.title', read_only=True)
    course_title = serializers.CharField(source='quiz.course.title', read_only=True)

    class Meta:
        model = QuizSubmission
        fields = [
            'id', 'quiz_title', 'course_title', 'student_name',
            'score', 'total_marks', 'passed', 'submitted_at'
        ]


# ==================== QUESTION (DOUBT) SERIALIZERS ====================

class QuestionSerializer(serializers.ModelSerializer):
    student_name = serializers.CharField(source='student.get_full_name', read_only=True)
    course_title = serializers.CharField(source='course.title', read_only=True)

    class Meta:
        model = Question
        fields = [
            'id', 'title', 'content', 'student', 'student_name',
            'course', 'course_title', 'is_answered', 'answer',
            'created_at', 'answered_at'
        ]
        read_only_fields = ['id', 'created_at', 'answered_at']

        
class StudentTopicPerformanceSerializer(serializers.ModelSerializer):
    class Meta:
        model = StudentTopicPerformance
        fields = [
            'id', 'student', 'topic',
            'attempts', 'correct',
            'avg_score', 'avg_time',
            'difficulty_level', 'updated_at'
        ]
        read_only_fields = ['id', 'updated_at']
        