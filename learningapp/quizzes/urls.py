from django.urls import path
from .views import StudentQuizListView

urlpatterns = [
    path('student/', StudentQuizListView.as_view()),
]
