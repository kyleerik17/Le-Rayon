from rest_framework.permissions import BasePermission

class IsBusinessMember(BasePermission):
    message = "Vous n'avez pas accès à cette entreprise."

    def has_object_permission(self, request, view, obj):
        return obj.memberships.filter(user=request.user, is_active=True).exists()
