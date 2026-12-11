from rest_framework import generics, permissions, status
from rest_framework.throttling import ScopedRateThrottle
from rest_framework.response import Response
from rest_framework.views import APIView
from rest_framework_simplejwt.exceptions import TokenError
from rest_framework_simplejwt.tokens import RefreshToken
from rest_framework_simplejwt.views import TokenObtainPairView, TokenRefreshView
from django.http import JsonResponse
from django.db import transaction
from django.db.models import Q
from django.middleware.csrf import get_token
from django.views.decorators.csrf import ensure_csrf_cookie
from businesses.models import Business, Membership
from inventory.models import (
    AuditLog,
    Product,
    PurchaseOrder,
    StockMovement,
    StockTransfer,
    Supplier,
)
from .serializers import DeleteAccountSerializer, RegisterSerializer, UserSerializer

class RegisterView(generics.GenericAPIView):
    serializer_class = RegisterSerializer
    permission_classes = [permissions.AllowAny]
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = "auth_register"

    def post(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = serializer.save()
        refresh = RefreshToken.for_user(user)
        return Response(
            {
                "message": "Compte et boutique créés avec succès.",
                "user": UserSerializer(user).data,
                "tokens": {
                    "refresh": str(refresh),
                    "access": str(refresh.access_token),
                },
            },
            status=status.HTTP_201_CREATED,
        )

class MeView(APIView):
    def get(self, request):
        return Response(UserSerializer(request.user).data)

    def get_throttles(self):
        if self.request.method == "DELETE":
            throttle = ScopedRateThrottle()
            throttle.scope = "auth_delete"
            return [throttle]
        return super().get_throttles()

    @transaction.atomic
    def delete(self, request):
        serializer = DeleteAccountSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        values = serializer.validated_data
        user = request.user

        if values["confirm_email"].strip().lower() != user.email.lower():
            return Response(
                {"confirm_email": ["Saisis l’adresse e-mail de ton compte pour confirmer."]},
                status=status.HTTP_400_BAD_REQUEST,
            )
        if not user.check_password(values["password"]):
            return Response(
                {"password": ["Le mot de passe est incorrect."]},
                status=status.HTTP_400_BAD_REQUEST,
            )

        owned_ids = list(
            Business.objects.select_for_update()
            .filter(owner=user)
            .values_list("id", flat=True)
        )
        if owned_ids and not values["delete_business_data"]:
            return Response(
                {"delete_business_data": ["Confirme aussi la suppression des boutiques et de leurs données."]},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if owned_ids and Membership.objects.filter(
            business_id__in=owned_ids,
        ).exclude(user=user).exists():
            return Response(
                {"detail": "Transfère d’abord la propriété des boutiques partagées avant de supprimer ce compte."},
                status=status.HTTP_409_CONFLICT,
            )

        linked_transfers = StockTransfer.objects.filter(
            Q(source_business_id__in=owned_ids) | Q(destination_business_id__in=owned_ids),
        ).exclude(source_business_id__in=owned_ids, destination_business_id__in=owned_ids)
        if owned_ids and linked_transfers.exists():
            return Response(
                {"detail": "Des transferts relient ces boutiques à d’autres entreprises. Résous-les avant la suppression."},
                status=status.HTTP_409_CONFLICT,
            )

        with transaction.atomic():
            locked_user = type(user).objects.select_for_update().get(pk=user.pk)
            # Retain other businesses' operational history without retaining this identity.
            StockMovement.objects.filter(created_by=locked_user).exclude(
                business_id__in=owned_ids,
            ).update(created_by=None)
            AuditLog.objects.filter(actor=locked_user).exclude(
                business_id__in=owned_ids,
            ).update(actor=None)
            PurchaseOrder.objects.filter(created_by=locked_user).exclude(
                business_id__in=owned_ids,
            ).update(created_by=None)
            StockTransfer.objects.filter(created_by=locked_user).update(created_by=None)
            StockTransfer.objects.filter(received_by=locked_user).update(received_by=None)
            StockTransfer.objects.filter(cancelled_by=locked_user).update(cancelled_by=None)

            if owned_ids:
                StockTransfer.objects.filter(
                    source_business_id__in=owned_ids,
                    destination_business_id__in=owned_ids,
                ).delete()
                PurchaseOrder.objects.filter(business_id__in=owned_ids).delete()
                StockMovement.objects.filter(business_id__in=owned_ids).delete()
                AuditLog.objects.filter(business_id__in=owned_ids).delete()
                Product.objects.filter(business_id__in=owned_ids).delete()
                Supplier.objects.filter(business_id__in=owned_ids).delete()
                Business.objects.filter(id__in=owned_ids).delete()

            locked_user.delete()

        return Response(status=status.HTTP_204_NO_CONTENT)


class LogoutView(APIView):
    permission_classes = [permissions.AllowAny]

    def post(self, request):
        raw_refresh = request.data.get("refresh")
        if not isinstance(raw_refresh, str) or not raw_refresh:
            return Response({"detail": "Le jeton de renouvellement est requis."}, status=400)
        try:
            RefreshToken(raw_refresh).blacklist()
        except TokenError:
            return Response({"detail": "Le jeton est invalide ou déjà révoqué."}, status=400)
        return Response(status=status.HTTP_205_RESET_CONTENT)


class LoginTokenView(TokenObtainPairView):
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = "auth_login"


class RefreshTokenView(TokenRefreshView):
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = "auth_refresh"


@ensure_csrf_cookie
def csrf_token_view(request):
    return JsonResponse({"csrfToken": get_token(request)})
