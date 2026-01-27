from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.authentication import TokenAuthentication
from rest_framework.decorators import api_view, permission_classes, authentication_classes
from django.db.models import Avg, Count, Q
from django.utils import timezone
from datetime import timedelta
from rest_framework.parsers import MultiPartParser, FormParser
from rest_framework.decorators import parser_classes
from .utils import update_topic_performance
from .utils import get_weak_topics


import os
import uuid
from datetime import datetime

from django.conf import settings
from django.core.files.storage import default_storage
from django.core.files.base import ContentFile

from .models import (
    Course, Module, Lesson, LessonProgress,
    Quiz, QuizQuestion, QuizSubmission, QuizAnswer,
    Enrollment, Question
)
from .serializers import (
    CourseDetailSerializer, ModuleSerializer, LessonSerializer,
    LessonProgressSerializer, QuizSerializer, QuizQuestionSerializer,
    QuizForStudentSerializer, QuizSubmissionSerializer,
    EnrollmentSerializer
)


# ==================== INSTRUCTOR VIEWS ====================

class InstructorStatsView(APIView):
    permission_classes = [IsAuthenticated]
    authentication_classes = [TokenAuthentication]

    def get(self, request):
        user = request.user
        
        if user.role != 'instructor':
            return Response(
                {'error': 'Only instructors can access this endpoint'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        courses = Course.objects.filter(instructor=user)
        total_courses = courses.count()
        total_students = Enrollment.objects.filter(
            course__in=courses
        ).values('student').distinct().count()
        total_quizzes = Quiz.objects.filter(course__in=courses).count()
        avg_score = QuizSubmission.objects.filter(
            quiz__course__in=courses
        ).aggregate(Avg('score'))['score__avg'] or 0
        
        return Response({
            'total_students': total_students,
            'total_courses': total_courses,
            'total_quizzes': total_quizzes,
            'avg_score': round(avg_score, 2)
        })


@api_view(['GET', 'POST'])
@authentication_classes([TokenAuthentication])
@permission_classes([IsAuthenticated])
def instructor_courses_view(request):
    """Handle both GET and POST for instructor courses"""
    user = request.user
    
    if user.role != 'instructor':
        return Response(
            {'error': 'Only instructors can access this endpoint'},
            status=status.HTTP_403_FORBIDDEN
        )
    
    if request.method == 'GET':
        courses = Course.objects.filter(instructor=user).annotate(
            student_count=Count('enrollments')
        )
        
        courses_data = [{
            'id': course.id,
            'title': course.title,
            'description': course.description,
            'student_count': course.student_count,
            'created_at': course.created_at.strftime('%Y-%m-%d')
        } for course in courses]
        
        return Response({'courses': courses_data})
    
    elif request.method == 'POST':
        title = request.data.get('title')
        description = request.data.get('description', '')
        
        if not title:
            return Response(
                {'error': 'Course title is required'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        try:
            course = Course.objects.create(
                instructor=user,
                title=title,
                description=description,
                is_active=True
            )
            
            return Response({
                'message': 'Course created successfully',
                'course': {
                    'id': course.id,
                    'title': course.title,
                    'description': course.description,
                    'created_at': course.created_at.strftime('%Y-%m-%d')
                }
            }, status=status.HTTP_201_CREATED)
            
        except Exception as e:
            return Response(
                {'error': str(e)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )


@api_view(['GET', 'POST'])
@authentication_classes([TokenAuthentication])
@permission_classes([IsAuthenticated])
def course_modules_view(request, course_id):
    """Get or create modules for a course"""
    user = request.user
    
    if user.role != 'instructor':
        return Response({'error': 'Only instructors can manage modules'}, status=403)
    
    try:
        course = Course.objects.get(id=course_id, instructor=user)
    except Course.DoesNotExist:
        return Response({'error': 'Course not found'}, status=404)
    
    if request.method == 'GET':
        modules = Module.objects.filter(course=course)

        serializer = ModuleSerializer(
            modules,
            many=True,
            context={'request': request}   # ✅ IMPORTANT
        )

        return Response({'modules': serializer.data})
    
    elif request.method == 'POST':
        title = request.data.get('title')
        description = request.data.get('description', '')
        order = request.data.get('order', 0)
        
        if not title:
            return Response({'error': 'Module title is required'}, status=400)
        
        module = Module.objects.create(
            course=course,
            title=title,
            description=description,
            order=order
        )

        serializer = ModuleSerializer(
            module,
            context={'request': request}   # ✅ IMPORTANT
        )

        return Response({
            'message': 'Module created successfully',
            'module': serializer.data
        }, status=201)




@api_view(['GET', 'POST'])
@authentication_classes([TokenAuthentication])
@permission_classes([IsAuthenticated])
@parser_classes([MultiPartParser, FormParser])
def module_lessons_view(request, module_id):

    user = request.user

    if user.role != 'instructor':
        return Response({'error': 'Only instructors can manage lessons'}, status=403)

    try:
        module = Module.objects.get(id=module_id, course__instructor=user)
    except Module.DoesNotExist:
        return Response({'error': 'Module not found'}, status=404)

    if request.method == 'GET':
        lessons = Lesson.objects.filter(module=module)
        serializer = LessonSerializer(
    lessons,
    many=True,
    context={'request': request}
)

        return Response({'lessons': serializer.data})

    elif request.method == 'POST':
        title = request.data.get('title')
        content = request.data.get('content', '')
        video = request.FILES.get('video')   # ✅ FILE
        duration_minutes = request.data.get('duration_minutes', 0)
        order = request.data.get('order', 0)

        if not title:
            return Response({'error': 'Lesson title is required'}, status=400)

        lesson = Lesson.objects.create(
            module=module,
            title=title,
            content=content,
            video=video,                     # ✅ FILE FIELD
            duration_minutes=duration_minutes,
            order=order
        )

        serializer = LessonSerializer(
    lesson,
    context={'request': request}
)

        return Response({
            'message': 'Lesson created successfully',
            'lesson': serializer.data
        }, status=201)

    
@api_view(['POST'])
@authentication_classes([TokenAuthentication])  # or JWTAuthentication
@permission_classes([IsAuthenticated])
def upload_video(request):
    user = request.user

    if user.role != 'instructor':
        return Response(
            {'error': 'Only instructors can upload videos'},
            status=status.HTTP_403_FORBIDDEN
        )

    if 'video' not in request.FILES:
        return Response(
            {'error': 'No video file provided'},
            status=status.HTTP_400_BAD_REQUEST
        )

    video_file = request.FILES['video']

    allowed_extensions = ['.mp4', '.mov', '.avi', '.mkv', '.webm']
    ext = os.path.splitext(video_file.name)[1].lower()

    if ext not in allowed_extensions:
        return Response(
            {'error': 'Invalid file type'},
            status=status.HTTP_400_BAD_REQUEST
        )

    filename = f"{datetime.now().strftime('%Y%m%d_%H%M%S')}_{uuid.uuid4().hex}{ext}"
    file_path = f'lesson_videos/{filename}'

    saved_path = default_storage.save(file_path, video_file)

    video_url = request.build_absolute_uri(settings.MEDIA_URL + saved_path)

    return Response({
        'message': 'Video uploaded successfully',
        'video_url': video_url
    }, status=status.HTTP_201_CREATED)



@api_view(['GET', 'POST'])
@authentication_classes([TokenAuthentication])
@permission_classes([IsAuthenticated])
def course_quizzes_view(request, course_id):
    """Get or create quizzes for a course - accessible by instructors and enrolled students"""
    user = request.user
    
    try:
        course = Course.objects.get(id=course_id)
    except Course.DoesNotExist:
        return Response({'error': 'Course not found'}, status=404)
    
    # Check permissions based on user role
    if user.role == 'instructor':
        # Instructor must own the course
        if course.instructor != user:
            return Response({'error': 'Unauthorized - not your course'}, status=403)
    elif user.role == 'student':
        # Student must be enrolled in the course
        if not Enrollment.objects.filter(student=user, course=course).exists():
            return Response({'error': 'You must be enrolled in this course'}, status=403)
    else:
        return Response({'error': 'Invalid user role'}, status=403)
    
    if request.method == 'GET':
        # Both instructors and students can view quizzes
        quizzes = Quiz.objects.filter(course=course, is_active=True)
        serializer = QuizSerializer(quizzes, many=True)
        return Response({'quizzes': serializer.data})
    
    elif request.method == 'POST':
        # Only instructors can create quizzes
        if user.role != 'instructor':
            return Response({'error': 'Only instructors can create quizzes'}, status=403)
        
        title = request.data.get('title')
        description = request.data.get('description', '')
        duration_minutes = request.data.get('duration_minutes', 30)
        passing_score = request.data.get('passing_score', 70.0)
        total_marks = request.data.get('total_marks', 100)
        module_id = request.data.get('module_id')
        
        if not title:
            return Response({'error': 'Quiz title is required'}, status=400)
        
        quiz_data = {
            'course': course,
            'title': title,
            'description': description,
            'duration_minutes': duration_minutes,
            'passing_score': passing_score,
            'total_marks': total_marks
        }
        
        if module_id:
            try:
                module = Module.objects.get(id=module_id, course=course)
                quiz_data['module'] = module
            except Module.DoesNotExist:
                pass
        
        quiz = Quiz.objects.create(**quiz_data)
        
        serializer = QuizSerializer(quiz)
        return Response({
            'message': 'Quiz created successfully',
            'quiz': serializer.data
        }, status=201)

@api_view(['POST'])
@authentication_classes([TokenAuthentication])
@permission_classes([IsAuthenticated])
def add_quiz_question(request, quiz_id):
    """Add a question to a quiz"""
    user = request.user
    
    if user.role != 'instructor':
        return Response({'error': 'Only instructors can add questions'}, status=403)
    
    try:
        quiz = Quiz.objects.get(id=quiz_id, course__instructor=user)
    except Quiz.DoesNotExist:
        return Response({'error': 'Quiz not found'}, status=404)
    
    question_text = request.data.get('question_text')
    option_a = request.data.get('option_a')
    option_b = request.data.get('option_b')
    option_c = request.data.get('option_c')
    option_d = request.data.get('option_d')
    correct_answer = request.data.get('correct_answer')
    marks = request.data.get('marks', 1)
    difficulty = request.data.get('difficulty', 'medium')
    explanation = request.data.get('explanation', '')
    order = request.data.get('order', 0)
    
    if not all([question_text, option_a, option_b, option_c, option_d, correct_answer]):
        return Response({'error': 'All fields are required'}, status=400)
    
    if correct_answer not in ['A', 'B', 'C', 'D']:
        return Response({'error': 'Correct answer must be A, B, C, or D'}, status=400)
    
    question = QuizQuestion.objects.create(
        quiz=quiz,
        question_text=question_text,
        option_a=option_a,
        option_b=option_b,
        option_c=option_c,
        option_d=option_d,
        correct_answer=correct_answer,
        marks=marks,
        difficulty=difficulty,
        explanation=explanation,
        order=order
    )
    
    serializer = QuizQuestionSerializer(question)
    return Response({
        'message': 'Question added successfully',
        'question': serializer.data
    }, status=201)


# Add these views to your views.py file after the existing quiz views

@api_view(['GET', 'DELETE'])
@authentication_classes([TokenAuthentication])
@permission_classes([IsAuthenticated])
def quiz_detail_view(request, quiz_id):
    """Get quiz details with all questions or delete quiz"""
    user = request.user
    
    if user.role != 'instructor':
        return Response({'error': 'Only instructors can access this'}, status=403)
    
    try:
        quiz = Quiz.objects.get(id=quiz_id, course__instructor=user)
    except Quiz.DoesNotExist:
        return Response({'error': 'Quiz not found'}, status=404)
    
    if request.method == 'GET':
        # Get all questions for this quiz
        questions = QuizQuestion.objects.filter(quiz=quiz).order_by('order')
        
        question_data = []
        for question in questions:
            question_data.append({
                'id': question.id,
                'question_text': question.question_text,
                'option_a': question.option_a,
                'option_b': question.option_b,
                'option_c': question.option_c,
                'option_d': question.option_d,
                'correct_answer': question.correct_answer,
                'marks': question.marks,
                'difficulty': question.difficulty,
                'explanation': question.explanation,
                'order': question.order,
            })
        
        quiz_data = {
            'id': quiz.id,
            'title': quiz.title,
            'description': quiz.description,
            'duration_minutes': quiz.duration_minutes,
            'total_marks': quiz.total_marks,
            'passing_score': quiz.passing_score,
            'question_count': questions.count(),
        }
        
        return Response({
            'quiz': quiz_data,
            'questions': question_data
        }, status=200)
    
    elif request.method == 'DELETE':
        # Delete the quiz
        quiz.delete()
        return Response({'message': 'Quiz deleted successfully'}, status=200)


@api_view(['DELETE'])
@authentication_classes([TokenAuthentication])
@permission_classes([IsAuthenticated])
def delete_question_view(request, question_id):
    """Delete a quiz question"""
    user = request.user
    
    if user.role != 'instructor':
        return Response({'error': 'Only instructors can delete questions'}, status=403)
    
    try:
        question = QuizQuestion.objects.get(id=question_id, quiz__course__instructor=user)
    except QuizQuestion.DoesNotExist:
        return Response({'error': 'Question not found'}, status=404)
    
    question.delete()
    return Response({'message': 'Question deleted successfully'}, status=200)

# ==================== STUDENT VIEWS ====================

# Add these updated views to your views.py file

@api_view(['GET'])
@authentication_classes([TokenAuthentication])
@permission_classes([IsAuthenticated])
def student_courses_view(request):
    """Get all available courses for students with enrollment details"""
    user = request.user
    
    if user.role != 'student':
        return Response({'error': 'Only students can access this'}, status=403)
    
    # Get all active courses
    all_courses = Course.objects.filter(is_active=True).annotate(
        student_count=Count('enrollments')
    )
    
    # Get enrollments for the current student
    enrollments = Enrollment.objects.filter(student=user).select_related('course')
    enrollment_dict = {e.course_id: e for e in enrollments}
    
    courses_data = []
    for course in all_courses:
        is_enrolled = course.id in enrollment_dict
        enrollment = enrollment_dict.get(course.id) if is_enrolled else None
        
        # Calculate lesson counts
        total_lessons = Lesson.objects.filter(module__course=course).count()
        
        course_info = {
            'id': course.id,
            'title': course.title,
            'description': course.description,
            'instructor_name': course.instructor.get_full_name() or course.instructor.email,
            'student_count': course.student_count,
            'is_enrolled': is_enrolled,
            'total_lessons': total_lessons,
            'created_at': course.created_at.strftime('%Y-%m-%d')
        }
        
        if is_enrolled and enrollment:
            # Get completed lessons count
            completed_lessons = LessonProgress.objects.filter(
                student=user,
                lesson__module__course=course,
                completed=True
            ).count()
            
            # Calculate progress (0.0 to 1.0)
            progress = (completed_lessons / total_lessons) if total_lessons > 0 else 0.0
            
            course_info.update({
                'progress': round(progress, 2),
                'completed_lessons': completed_lessons,
                'enrolled_at': enrollment.enrolled_at.isoformat(),
                'last_accessed': enrollment.last_accessed.isoformat() if hasattr(enrollment, 'last_accessed') and enrollment.last_accessed else None,
            })
        else:
            course_info.update({
                'progress': 0.0,
                'completed_lessons': 0,
            })
        
        courses_data.append(course_info)
    
    return Response(courses_data)


@api_view(['GET'])
@authentication_classes([TokenAuthentication])
@permission_classes([IsAuthenticated])
def student_stats_view(request):
    """Get student enrollment statistics"""
    user = request.user
    
    if user.role != 'student':
        return Response({'error': 'Only students can access this'}, status=403)
    
    # Get enrolled courses
    enrollments = Enrollment.objects.filter(student=user)
    total_courses = enrollments.count()
    
    # Calculate total completed lessons (estimate hours as 30 min per lesson)
    total_completed_lessons = LessonProgress.objects.filter(
        student=user,
        completed=True
    ).count()
    total_hours = int(total_completed_lessons * 0.5)  # 30 min per lesson
    
    # Get completed quizzes
    completed_quizzes = QuizSubmission.objects.filter(student=user).count()
    
    # Calculate average progress
    if total_courses > 0:
        progresses = []
        for enrollment in enrollments:
            course = enrollment.course
            total_lessons = Lesson.objects.filter(module__course=course).count()
            if total_lessons > 0:
                completed = LessonProgress.objects.filter(
                    student=user,
                    lesson__module__course=course,
                    completed=True
                ).count()
                progress = completed / total_lessons
                progresses.append(progress)
        
        average_progress = sum(progresses) / len(progresses) if progresses else 0.0
    else:
        average_progress = 0.0
    
    return Response({
        'total_courses': total_courses,
        'total_hours': total_hours,
        'completed_quizzes': completed_quizzes,
        'average_progress': round(average_progress, 2)
    })


@api_view(['GET'])
@authentication_classes([TokenAuthentication])
@permission_classes([IsAuthenticated])
def student_activity_view(request):
    """Get student's recent activity"""
    user = request.user
    
    if user.role != 'student':
        return Response({'error': 'Only students can access this'}, status=403)
    
    activities = []
    
    # Recent quiz submissions
    recent_quizzes = QuizSubmission.objects.filter(
        student=user
    ).select_related('quiz').order_by('-submitted_at')[:5]
    
    for submission in recent_quizzes:
        activities.append({
            'title': f'Completed Quiz: {submission.quiz.title}',
            'time': _get_time_ago(submission.submitted_at),
            'type': 'quiz',
            'timestamp': submission.submitted_at.isoformat()
        })
    
    # Recent lesson completions
    recent_lessons = LessonProgress.objects.filter(
        student=user,
        completed=True,
        completed_at__isnull=False
    ).select_related('lesson').order_by('-completed_at')[:5]
    
    for progress in recent_lessons:
        activities.append({
            'title': f'Completed Lesson: {progress.lesson.title}',
            'time': _get_time_ago(progress.completed_at),
            'type': 'lesson',
            'timestamp': progress.completed_at.isoformat()
        })
    
    # Recent enrollments
    recent_enrollments = Enrollment.objects.filter(
        student=user
    ).select_related('course').order_by('-enrolled_at')[:3]
    
    for enrollment in recent_enrollments:
        activities.append({
            'title': f'Enrolled in: {enrollment.course.title}',
            'time': _get_time_ago(enrollment.enrolled_at),
            'type': 'enrollment',
            'timestamp': enrollment.enrolled_at.isoformat()
        })
    
    # Sort by timestamp and return top 10
    activities.sort(key=lambda x: x['timestamp'], reverse=True)
    
    return Response(activities[:10])


def _get_time_ago(dt):
    """Helper function to convert datetime to human readable format"""
    now = timezone.now()
    diff = now - dt
    
    if diff.days > 0:
        if diff.days == 1:
            return "1 day ago"
        elif diff.days < 7:
            return f"{diff.days} days ago"
        elif diff.days < 30:
            weeks = diff.days // 7
            return f"{weeks} week{'s' if weeks > 1 else ''} ago"
        else:
            months = diff.days // 30
            return f"{months} month{'s' if months > 1 else ''} ago"
    
    hours = diff.seconds // 3600
    if hours > 0:
        return f"{hours} hour{'s' if hours > 1 else ''} ago"
    
    minutes = diff.seconds // 60
    if minutes > 0:
        return f"{minutes} minute{'s' if minutes > 1 else ''} ago"
    
    return "Just now"


@api_view(['POST'])
@authentication_classes([TokenAuthentication])
@permission_classes([IsAuthenticated])
def enroll_course(request, course_id):
    """Enroll student in a course"""
    user = request.user
    
    if user.role != 'student':
        return Response({'error': 'Only students can enroll'}, status=403)
    
    try:
        course = Course.objects.get(id=course_id, is_active=True)
    except Course.DoesNotExist:
        return Response({'error': 'Course not found'}, status=404)
    
    # Check if already enrolled
    if Enrollment.objects.filter(student=user, course=course).exists():
        return Response({'error': 'Already enrolled in this course'}, status=400)
    
    enrollment = Enrollment.objects.create(student=user, course=course)
    
    return Response({
        'message': 'Successfully enrolled in course',
        'enrollment_id': enrollment.id
    }, status=201)


@api_view(['GET'])
@authentication_classes([TokenAuthentication])
@permission_classes([IsAuthenticated])
def course_detail_view(request, course_id):
    """Get detailed course information with modules and lessons"""
    user = request.user
    
    try:
        course = Course.objects.get(id=course_id)
    except Course.DoesNotExist:
        return Response({'error': 'Course not found'}, status=404)
    
    # Check if student is enrolled (if student)
    is_enrolled = False
    if user.role == 'student':
        is_enrolled = Enrollment.objects.filter(student=user, course=course).exists()
        if not is_enrolled:
            return Response({'error': 'You must enroll in this course first'}, status=403)
    
    serializer = CourseDetailSerializer(
    course,
    context={'request': request}
)

    return Response(serializer.data)


@api_view(['GET', 'POST'])
@authentication_classes([TokenAuthentication])
@permission_classes([IsAuthenticated])
def lesson_progress_view(request, lesson_id):
    """Get or update lesson progress"""
    user = request.user
    
    if user.role != 'student':
        return Response({'error': 'Only students can track progress'}, status=403)
    
    try:
        lesson = Lesson.objects.get(id=lesson_id)
    except Lesson.DoesNotExist:
        return Response({'error': 'Lesson not found'}, status=404)
    
    # Check if student is enrolled in the course
    if not Enrollment.objects.filter(
        student=user,
        course=lesson.module.course
    ).exists():
        return Response({'error': 'You must be enrolled in this course'}, status=403)
    
    if request.method == 'GET':
        progress, created = LessonProgress.objects.get_or_create(
            student=user,
            lesson=lesson
        )
        serializer = LessonProgressSerializer(progress)
        return Response(serializer.data)
    
    elif request.method == 'POST':
        completed = request.data.get('completed', False)
        time_spent = request.data.get('time_spent_minutes', 0)
        
        progress, created = LessonProgress.objects.get_or_create(
            student=user,
            lesson=lesson
        )
        
        progress.completed = completed
        progress.time_spent_minutes += int(time_spent)
        
        if completed and not progress.completed_at:
            progress.completed_at = timezone.now()
        
        progress.save()
        
        # Update course progress
        _update_course_progress(user, lesson.module.course)
        
        serializer = LessonProgressSerializer(progress)
        return Response({
            'message': 'Progress updated successfully',
            'progress': serializer.data
        })


def _update_course_progress(student, course):
    """Helper function to update overall course progress"""
    enrollment = Enrollment.objects.get(student=student, course=course)
    
    total_lessons = Lesson.objects.filter(module__course=course).count()
    if total_lessons == 0:
        return
    
    completed_lessons = LessonProgress.objects.filter(
        student=student,
        lesson__module__course=course,
        completed=True
    ).count()
    
    progress = (completed_lessons / total_lessons) * 100
    enrollment.progress = round(progress, 2)
    
    if progress >= 100:
        enrollment.completed = True
    
    enrollment.save()


@api_view(['GET'])
@authentication_classes([TokenAuthentication])
@permission_classes([IsAuthenticated])
def student_quiz_view(request, quiz_id):
    """Get quiz for student to take"""
    user = request.user
    
    if user.role != 'student':
        return Response({'error': 'Only students can take quizzes'}, status=403)
    
    try:
        quiz = Quiz.objects.get(id=quiz_id, is_active=True)
    except Quiz.DoesNotExist:
        return Response({'error': 'Quiz not found'}, status=404)
    
    # Check if student is enrolled
    if not Enrollment.objects.filter(student=user, course=quiz.course).exists():
        return Response({'error': 'You must be enrolled in this course'}, status=403)
    
    serializer = QuizForStudentSerializer(quiz)
    return Response(serializer.data)


@api_view(['POST'])
@authentication_classes([TokenAuthentication])
@permission_classes([IsAuthenticated])
def submit_quiz(request, quiz_id):
    user = request.user

    if user.role != 'student':
        return Response({'error': 'Only students can submit quizzes'}, status=403)

    try:
        quiz = Quiz.objects.get(id=quiz_id, is_active=True)
    except Quiz.DoesNotExist:
        return Response({'error': 'Quiz not found'}, status=404)

    if not Enrollment.objects.filter(student=user, course=quiz.course).exists():
        return Response({'error': 'You must be enrolled in this course'}, status=403)

    answers = request.data.get('answers', {})
    time_taken = request.data.get('time_taken_minutes', 0)

    if not answers:
        return Response({'error': 'No answers provided'}, status=400)

    total_marks = 0
    obtained_marks = 0
    answer_details = []

    for question_id, selected_answer in answers.items():
        try:
            question = QuizQuestion.objects.get(id=question_id, quiz=quiz)
            total_marks += question.marks

            is_correct = question.correct_answer == selected_answer.upper()
            marks = question.marks if is_correct else 0
            obtained_marks += marks

            answer_details.append({
                'question': question,
                'selected_answer': selected_answer.upper(),
                'is_correct': is_correct,
                'marks_obtained': marks
            })
        except QuizQuestion.DoesNotExist:
            continue

    score_percentage = (obtained_marks / total_marks * 100) if total_marks > 0 else 0

    submission = QuizSubmission.objects.create(
        quiz=quiz,
        student=user,
        score=round(score_percentage, 2),
        total_marks=total_marks,
        time_taken_minutes=time_taken
    )

    for answer_data in answer_details:
        QuizAnswer.objects.create(
            submission=submission,
            question=answer_data['question'],
            selected_answer=answer_data['selected_answer'],
            is_correct=answer_data['is_correct'],
            marks_obtained=answer_data['marks_obtained']
        )

    # 🔥 ADAPTIVE LEARNING ENGINE CALL
    update_topic_performance(
        student=user,
        quiz=quiz,
        score=score_percentage,
        time_taken=time_taken
    )

    serializer = QuizSubmissionSerializer(submission)
    return Response({
        'message': 'Quiz submitted successfully',
        'submission': serializer.data
    }, status=201)


@api_view(['GET'])
@authentication_classes([TokenAuthentication])
@permission_classes([IsAuthenticated])
def quiz_submission_view(request, quiz_id):
    user = request.user

    if user.role != 'student':
        return Response({'error': 'Only students allowed'}, status=403)

    submission = QuizSubmission.objects.filter(
        student=user,
        quiz_id=quiz_id
    ).order_by('-submitted_at').first()

    if not submission:
        return Response({'message': 'No submission found'}, status=404)

    serializer = QuizSubmissionSerializer(submission)
    return Response({'submission': serializer.data}, status=200)



@api_view(['GET'])
@authentication_classes([TokenAuthentication])
@permission_classes([IsAuthenticated])
def quiz_history_view(request):
    """Get student's quiz submission history"""
    user = request.user
    
    if user.role != 'student':
        return Response({'error': 'Only students can view history'}, status=403)
    
    submissions = QuizSubmission.objects.filter(student=user).order_by('-submitted_at')
    serializer = QuizSubmissionSerializer(submissions, many=True)
    
    return Response({'submissions': serializer.data})


# ==================== ACTIVITY VIEW ====================

class InstructorActivityView(APIView):
    permission_classes = [IsAuthenticated]
    authentication_classes = [TokenAuthentication]

    def get(self, request):
        user = request.user
        
        if user.role != 'instructor':
            return Response(
                {'error': 'Only instructors can access this endpoint'},
                status=status.HTTP_403_FORBIDDEN
            )
        
        activities = []
        courses = Course.objects.filter(instructor=user)
        
        recent_submissions = QuizSubmission.objects.filter(
            quiz__course__in=courses,
            submitted_at__gte=timezone.now() - timedelta(days=7)
        ).select_related('student', 'quiz').order_by('-submitted_at')[:5]
        
        for submission in recent_submissions:
            student_name = submission.student.get_full_name() or submission.student.email
            activities.append({
                'type': 'submission',
                'title': 'New submission',
                'description': f'{student_name} submitted {submission.quiz.title}',
                'time_ago': self._get_time_ago(submission.submitted_at)
            })
        
        recent_enrollments = Enrollment.objects.filter(
            course__in=courses,
            enrolled_at__gte=timezone.now() - timedelta(days=7)
        ).select_related('student', 'course').order_by('-enrolled_at')[:5]
        
        for enrollment in recent_enrollments:
            student_name = enrollment.student.get_full_name() or enrollment.student.email
            activities.append({
                'type': 'enrollment',
                'title': 'Student enrolled',
                'description': f'{student_name} joined {enrollment.course.title}',
                'time_ago': self._get_time_ago(enrollment.enrolled_at)
            })
        
        recent_questions = Question.objects.filter(
            course__in=courses,
            created_at__gte=timezone.now() - timedelta(days=7)
        ).select_related('student', 'course').order_by('-created_at')[:5]
        
        for question in recent_questions:
            student_name = question.student.get_full_name() or question.student.email
            activities.append({
                'type': 'question',
                'title': 'Question posted',
                'description': f'{student_name} asked about {question.title}',
                'time_ago': self._get_time_ago(question.created_at)
            })
        
        return Response({'activities': activities[:10]})
    
    def _get_time_ago(self, dt):
        now = timezone.now()
        diff = now - dt
        
        if diff.days > 0:
            if diff.days == 1:
                return "1 day ago"
            elif diff.days < 7:
                return f"{diff.days} days ago"
            elif diff.days < 30:
                weeks = diff.days // 7
                return f"{weeks} week{'s' if weeks > 1 else ''} ago"
            else:
                months = diff.days // 30
                return f"{months} month{'s' if months > 1 else ''} ago"
        
        hours = diff.seconds // 3600
        if hours > 0:
            return f"{hours} hour{'s' if hours > 1 else ''} ago"
        
        minutes = diff.seconds // 60
        if minutes > 0:
            return f"{minutes} minute{'s' if minutes > 1 else ''} ago"
        
        return "Just now"
    
@api_view(['GET'])
@authentication_classes([TokenAuthentication])
@permission_classes([IsAuthenticated])
def student_weak_topics_view(request):
    user = request.user

    if user.role != 'student':
        return Response({'error': 'Only students allowed'}, status=403)

    weak_topics = get_weak_topics(user)

    data = [
        {
            'topic': wt.topic,
            'avg_score': round(wt.avg_score, 2),
            'difficulty_level': wt.difficulty_level,
            'attempts': wt.attempts
        }
        for wt in weak_topics
    ]

    return Response({'weak_topics': data})


@api_view(['POST'])
@authentication_classes([TokenAuthentication])
@permission_classes([IsAuthenticated])
def generate_adaptive_quiz(request):
    student = request.user

    # 1️⃣ Ensure student role
    if student.role != 'student':
        return Response({'error': 'Only students allowed'}, status=403)

    # 2️⃣ Ensure enrollment exists
    enrollment = student.enrollments.first()
    if not enrollment:
        return Response({'message': 'No enrolled course'}, status=204)

    # 3️⃣ Get weak topics
    weak_topics = get_weak_topics(student)
    if not weak_topics.exists():
        return Response({'message': 'No weak topics'}, status=204)

    questions = []

    for topic in weak_topics:
        questions += list(
           QuizQuestion.objects.filter(
    difficulty=topic.difficulty_level
).filter(
    Q(quiz__module__title=topic.topic) |
    Q(quiz__course__title=topic.topic)
)
.order_by('?')[:5]
        )

    if not questions:
        return Response({'message': 'No matching questions'}, status=204)

    # 4️⃣ Create quiz
    quiz = Quiz.objects.create(
        course=enrollment.course,
        title="Adaptive Quiz",
        description="Personalized quiz based on weak areas",
        duration_minutes=15,
        passing_score=60,
        total_marks=sum(q.marks for q in questions),
        is_active=True
    )

    # 5️⃣ COPY questions (not move)
    for i, q in enumerate(questions):
        QuizQuestion.objects.create(
            quiz=quiz,
            question_text=q.question_text,
            option_a=q.option_a,
            option_b=q.option_b,
            option_c=q.option_c,
            option_d=q.option_d,
            correct_answer=q.correct_answer,
            marks=q.marks,
            difficulty=q.difficulty,
            explanation=q.explanation,
            order=i + 1
        )

    return Response(
        {'quiz_id': quiz.id},
        status=201
    )


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def has_weak_topics(request):
    return Response({
        'has_weak_topics': get_weak_topics(request.user).exists()
    })


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def check_weak_topics(request):
    weak_topics = get_weak_topics(request.user)

    return Response({
        'has_weak_topics': weak_topics.exists(),
        'weak_topics': [
            {
                'topic': t.topic,
                'avg_score': t.avg_score,
                'difficulty': t.difficulty_level
            } for t in weak_topics
        ]
    })
