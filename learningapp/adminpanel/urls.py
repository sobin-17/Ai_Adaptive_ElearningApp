from django.urls import path
from .views import AdminDashboardView, CreateInstructorView, InstructorDetailView, InstructorListView, StudentDetailView, StudentListCreateView

urlpatterns = [
    path('dashboard/', AdminDashboardView.as_view()),
    path('students/', StudentListCreateView.as_view()),
path('students/<int:pk>/', StudentDetailView.as_view()),
path('create-instructor/', CreateInstructorView.as_view()),
path('instructors/', InstructorListView.as_view()),
path('instructors/<int:pk>/', InstructorDetailView.as_view()),

]
