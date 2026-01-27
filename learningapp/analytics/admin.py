from django.contrib import admin
from .models import Topic, Quiz, QuizAttempt, Lesson, LessonTime

admin.site.register(Topic)
admin.site.register(Quiz)
admin.site.register(QuizAttempt)
admin.site.register(Lesson)
admin.site.register(LessonTime)
