from django.conf import settings
from django.db import models

User = settings.AUTH_USER_MODEL


class Topic(models.Model):
    name = models.CharField(max_length=100)

    def __str__(self):
        return self.name


class Quiz(models.Model):
    title = models.CharField(max_length=200)
    topic = models.ForeignKey(Topic, on_delete=models.CASCADE)

    def __str__(self):
        return self.title


class QuizAttempt(models.Model):
    student = models.ForeignKey(User, on_delete=models.CASCADE)
    quiz = models.ForeignKey(Quiz, on_delete=models.CASCADE)
    score = models.IntegerField()
    total_questions = models.IntegerField()
    time_spent_minutes = models.IntegerField()
    completed_at = models.DateTimeField(auto_now_add=True)

    def percentage(self):
        return (self.score / self.total_questions) * 100


class Lesson(models.Model):
    title = models.CharField(max_length=200)
    topic = models.ForeignKey(Topic, on_delete=models.CASCADE)
    course_title = models.CharField(max_length=200)
    difficulty_level = models.CharField(
        max_length=10,
        choices=[('easy', 'Easy'), ('medium', 'Medium'), ('hard', 'Hard')],
        default='medium'
    )
    estimated_duration = models.IntegerField()  # minutes

    def __str__(self):
        return self.title


class LessonTime(models.Model):
    student = models.ForeignKey(User, on_delete=models.CASCADE)
    lesson = models.ForeignKey(Lesson, on_delete=models.CASCADE)
    time_spent_minutes = models.IntegerField()
    created_at = models.DateTimeField(auto_now_add=True)
