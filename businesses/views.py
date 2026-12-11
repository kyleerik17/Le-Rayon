from rest_framework import generics
from rest_framework.permissions import IsAuthenticated
from .models import Business
from .serializers import BusinessSerializer

class MyBusinessesView(generics.ListAPIView):
    serializer_class = BusinessSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        return Business.objects.filter(
            memberships__user=self.request.user,
            memberships__is_active=True,
            is_active=True,
        ).distinct().order_by("name")
