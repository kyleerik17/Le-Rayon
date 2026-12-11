from rest_framework import serializers
from .models import Business

class BusinessSerializer(serializers.ModelSerializer):
    role = serializers.SerializerMethodField()

    class Meta:
        model = Business
        fields = ["id", "name", "phone", "address", "currency", "role", "created_at"]
        read_only_fields = ["id", "currency", "created_at", "role"]

    def get_role(self, obj):
        request = self.context.get("request")
        if request is None:
            return None
        membership = obj.memberships.filter(
            user=request.user,
            is_active=True,
        ).first()
        return membership.role if membership else None
