from django.db import models
from django.conf import settings

User = settings.AUTH_USER_MODEL


class Concept(models.Model):
    topic = models.CharField(max_length=100, unique=True)
    explanation = models.TextField()
    steps = models.JSONField(default=list)

    def __str__(self):
        return self.topic


class Doubt(models.Model):
    student = models.ForeignKey(User, on_delete=models.CASCADE)
    question = models.TextField()
    answer = models.TextField()
    confidence = models.FloatField(default=0.0)
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return self.question[:50]
