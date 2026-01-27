from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from .models import Quiz

class StudentQuizListView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        quizzes = Quiz.objects.all()
        return Response([
            {
                "id": q.id,
                "title": q.title,
                "duration": q.duration_minutes,
                "total_questions": q.questions.count()
            } for q in quizzes
        ])
