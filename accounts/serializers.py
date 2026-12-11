from django.contrib.auth import get_user_model
from django.contrib.auth.password_validation import validate_password
from django.db import transaction
from rest_framework import serializers
from businesses.models import Business, Membership

User = get_user_model()

class RegisterSerializer(serializers.Serializer):
    email = serializers.EmailField()
    password = serializers.CharField(write_only=True, min_length=12, trim_whitespace=False)
    first_name = serializers.CharField(max_length=150)
    last_name = serializers.CharField(max_length=150)
    phone = serializers.CharField(max_length=30, required=False, allow_blank=True)
    business_name = serializers.CharField(max_length=180)

    def validate_email(self, value):
        value = value.lower().strip()
        if User.objects.filter(email__iexact=value).exists():
            raise serializers.ValidationError("Cette adresse e-mail est déjà utilisée.")
        return value

    def validate_password(self, value):
        candidate = User(email=self.initial_data.get("email", ""))
        validate_password(value, user=candidate)
        return value

    @transaction.atomic
    def create(self, validated_data):
        business_name = validated_data.pop("business_name").strip()
        password = validated_data.pop("password")
        user = User(**validated_data)
        user.email = user.email.lower()
        user.set_password(password)
        user.save()

        business = Business.objects.create(
            name=business_name,
            owner=user,
        )
        Membership.objects.create(
            business=business,
            user=user,
            role=Membership.Role.OWNER,
            is_active=True,
        )
        return user

class UserSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = ["id", "email", "first_name", "last_name", "phone"]


class DeleteAccountSerializer(serializers.Serializer):
    password = serializers.CharField(write_only=True, trim_whitespace=False)
    confirm_email = serializers.EmailField()
    delete_business_data = serializers.BooleanField()
