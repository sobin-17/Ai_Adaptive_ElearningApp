from django.db import models

class Quiz(models.Model):
    title = models.CharField(max_length=200)
    duration_minutes = models.IntegerField()

    def __str__(self):
        return self.title
