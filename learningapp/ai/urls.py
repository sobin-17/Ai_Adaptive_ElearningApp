from django.urls import path
from .views import ai_doubt_solver

urlpatterns = [
    path('ask/', ai_doubt_solver, name='ai-doubt-solver'),
]
