from rest_framework.views import APIView
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework import status
from users.permissions import IsAdmin
from django.contrib.auth import get_user_model
from courses.models import Course

User = get_user_model()

class AdminDashboardView(APIView):
    permission_classes = [IsAuthenticated, IsAdmin]

    def get(self, request):
        return Response({
            "total_students": User.objects.filter(role='student').count(),
            "total_instructors": User.objects.filter(role='instructor').count(),
            "total_courses": Course.objects.count()
        })
class StudentListCreateView(APIView):
    permission_classes = [IsAuthenticated, IsAdmin]

    def get(self, request):
        students = User.objects.filter(role='student')
        data = [{
            "id": s.id,
            "email": s.email,
            "name": s.get_full_name(),
            "is_active": s.is_active
        } for s in students]
        return Response(data)

    def post(self, request):
        user = User.objects.create_user(
            email=request.data['email'],
            password=request.data['password'],
            role='student'
        )
        return Response({"message": "Student created"}, status=201)
    
class StudentDetailView(APIView):
    permission_classes = [IsAuthenticated, IsAdmin]

    def delete(self, request, pk):
        User.objects.filter(id=pk, role='student').delete()
        return Response({"message": "Student deleted"})

    def patch(self, request, pk):
        student = User.objects.get(id=pk)
        student.is_active = not student.is_active
        student.save()
        return Response({"message": "Status updated"})


class CreateInstructorView(APIView):
    permission_classes = [IsAuthenticated, IsAdmin]

    def post(self, request):
        User.objects.create_user(
            email=request.data['email'],
            password=request.data['password'],
            role='instructor'
        )
        return Response({"message": "Instructor created"}, status=201)


class InstructorListView(APIView):
    permission_classes = [IsAuthenticated, IsAdmin]

    def get(self, request):
        instructors = User.objects.filter(role='instructor')

        data = [
            {
                "id": i.id,
                "email": i.email,
                "name": i.get_full_name(),
                "is_active": i.is_active
            }
            for i in instructors
        ]

        return Response(data)
    
class InstructorDetailView(APIView):
    permission_classes = [IsAuthenticated, IsAdmin]

    def patch(self, request, pk):
        try:
            instructor = User.objects.get(id=pk, role='instructor')
        except User.DoesNotExist:
            return Response(
                {"error": "Instructor not found"},
                status=status.HTTP_404_NOT_FOUND
            )

        instructor.is_active = not instructor.is_active
        instructor.save()

        return Response({
            "message": "Instructor status updated",
            "is_active": instructor.is_active
        })

    def delete(self, request, pk):
        try:
            instructor = User.objects.get(id=pk, role='instructor')
        except User.DoesNotExist:
            return Response(
                {"error": "Instructor not found"},
                status=status.HTTP_404_NOT_FOUND
            )

        instructor.delete()
        return Response(
            {"message": "Instructor deleted"},
            status=status.HTTP_204_NO_CONTENT
        )    