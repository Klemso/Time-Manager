"""
User Serializers
Handles serialization/deserialization of User model data.
Provides clean, secure, and maintainable data transformation.
"""

from rest_framework import serializers
from django.contrib.auth import get_user_model
from django.core.exceptions import ValidationError as DjangoValidationError
import re

from .utils import (
    extract_username_from_email,
    normalize_email,
    validate_user_password,
    is_email_unique,
)

User = get_user_model()


def validate_french_phone(phone_number):
    """
    Valide un numéro de téléphone français.
    Formats acceptés:
    - +33 6 12 34 56 78
    - +33612345678
    - 06 12 34 56 78
    - 0612345678
    """
    french_phone_pattern = r'^(?:\+33|0)[67](?:\s?\d{2}){4}$|^(?:\+33|0)[67]\d{8}$'
    
    cleaned_phone = phone_number.replace(' ', '')
    
    if not re.match(french_phone_pattern, cleaned_phone):
        raise serializers.ValidationError(
            "Le numéro de téléphone doit être un numéro français valide "
            "(ex: 06(7) 12 34 56 78 / +33 6(7) 12 34 56 78)"
        )
    
    return phone_number


class UserSerializer(serializers.ModelSerializer):
    """
    Basic User Serializer for reading user data.
    Excludes sensitive fields like password.
    Used for GET requests (list, detail).
    """
    class Meta:
        model = User
        fields = [
            'id',
            'username',
            'email',
            'first_name',
            'last_name',
            'phone',
            'role',
            'is_active',
            'is_superuser',
            'date_joined',
        ]
        read_only_fields = ['id', 'username', 'date_joined']


class UserCreateSerializer(serializers.ModelSerializer):
    """
    Serializer for creating new users (MANAGER & superuser only).
    Handles password validation and username generation from email.
    """
    password = serializers.CharField(
        write_only=True,
        required=True,
        style={'input_type': 'password'}
    )
    password_confirm = serializers.CharField(
        write_only=True,
        required=False,
        style={'input_type': 'password'}
    )

    class Meta:
        model = User
        fields = [
            'email',
            'password',
            'password_confirm',
            'first_name',
            'last_name',
            'phone',
            'role',
            'is_active',
        ]

    def validate_email(self, value):
        """Ensure email is unique and valid."""
        normalized_email = normalize_email(value)
        if not is_email_unique(normalized_email):
            raise serializers.ValidationError("Un utilisateur avec cet email existe déjà.")
        return normalized_email

    def validate_phone(self, value):
        """Validate French phone number and check uniqueness."""
        validate_french_phone(value)
        if User.objects.filter(phone=value).exists():
            raise serializers.ValidationError("Un utilisateur avec ce numéro de téléphone existe déjà.")
        return value

    def validate_password(self, value):
        """Validate password using Django's password validators."""
        try:
            validate_user_password(value)
        except DjangoValidationError as e:
            raise serializers.ValidationError(list(e.messages))
        return value

    def validate(self, attrs):
        """Validate that passwords match if password_confirm is provided."""
        password = attrs.get('password')
        password_confirm = attrs.pop('password_confirm', None)
        
        if password_confirm and password != password_confirm:
            raise serializers.ValidationError({
                'password_confirm': "Les mots de passe ne correspondent pas."
            })
        
        return attrs

    def create(self, validated_data):
        """Create user with hashed password and auto-generated username."""
        email = validated_data.pop('email')
        password = validated_data.pop('password')
        
        username = extract_username_from_email(email)
        
        user = User.objects.create_user(
            username=username,
            email=email,
            password=password,
            **validated_data
        )
        
        return user


class UserLoginSerializer(serializers.Serializer):
    """
    Serializer for user login.
    Validates email and password credentials.
    """
    email = serializers.EmailField(required=True)
    password = serializers.CharField(
        required=True,
        write_only=True,
        style={'input_type': 'password'}
    )

    def validate_email(self, value):
        """Normalize email to lowercase."""
        return normalize_email(value)


class UserUpdateSerializer(serializers.ModelSerializer):
    """
    Serializer for updating user data.
    Allows updating all fields except username (derived from email).
    """
    password = serializers.CharField(
        write_only=True,
        required=False,
        allow_blank=True,
        style={'input_type': 'password'}
    )

    class Meta:
        model = User
        fields = [
            'email',
            'first_name',
            'last_name',
            'phone',
            'role',
            'is_active',
            'password',
        ]

    def validate_email(self, value):
        """Ensure email is unique (except for current user)."""
        user = self.instance
        normalized_email = normalize_email(value)
        if not is_email_unique(normalized_email, exclude_user_id=user.id):
            raise serializers.ValidationError("Un utilisateur avec cet email existe déjà.")
        return normalized_email

    def validate_phone(self, value):
        """Validate French phone number and check uniqueness (except for current user)."""
        validate_french_phone(value)
        if User.objects.filter(phone=value).exclude(id=self.instance.id).exists():
            raise serializers.ValidationError("Un utilisateur avec ce numéro de téléphone existe déjà.")
        return value

    def validate_password(self, value):
        """Validate password if provided."""
        if value:  
            try:
                validate_user_password(value)
            except DjangoValidationError as e:
                raise serializers.ValidationError(list(e.messages))
        return value

    def update(self, instance, validated_data):
        """Update user, handling password and email changes."""
        password = validated_data.pop('password', None)
        email = validated_data.get('email')
        
        if email and email != instance.email:
            instance.username = extract_username_from_email(email)
        
        for attr, value in validated_data.items():
            setattr(instance, attr, value)
        
        if password:
            instance.set_password(password)
        
        instance.save()
        return instance


class UserSelfUpdateSerializer(serializers.ModelSerializer):
    """
    (Kept for internals if needed) – not exposed as an endpoint anymore.
    """
    password = serializers.CharField(
        write_only=True,
        required=False,
        allow_blank=True,
        style={'input_type': 'password'}
    )
    password_confirm = serializers.CharField(
        write_only=True,
        required=False,
        allow_blank=True,
        style={'input_type': 'password'}
    )

    class Meta:
        model = User
        fields = [
            'first_name',
            'last_name',
            'phone',
            'password',
            'password_confirm',
        ]

    def validate_password(self, value):
        """Validate password if provided."""
        if value:
            try:
                validate_user_password(value)
            except DjangoValidationError as e:
                raise serializers.ValidationError(list(e.messages))
        return value

    def validate_phone(self, value):
        """Validate French phone number and check uniqueness (except for current user)."""
        if value:
            validate_french_phone(value)
            if User.objects.filter(phone=value).exclude(id=self.instance.id).exists():
                raise serializers.ValidationError("Un utilisateur avec ce numéro de téléphone existe déjà.")
        return value

    def validate(self, attrs):
        """Validate that passwords match if provided."""
        password = attrs.get('password')
        password_confirm = attrs.pop('password_confirm', None)
        
        if password and password_confirm and password != password_confirm:
            raise serializers.ValidationError({
                'password_confirm': "Les mots de passe ne correspondent pas."
            })
        
        return attrs

    def update(self, instance, validated_data):
        """Update user's own data."""
        password = validated_data.pop('password', None)
        
        for attr, value in validated_data.items():
            setattr(instance, attr, value)
        
        if password:
            instance.set_password(password)
        
        instance.save()
        return instance


class UserLoginResponseSerializer(serializers.Serializer):
    """
    Serializer for the login response data.
    Includes user info and JWT tokens.
    """
    id = serializers.UUIDField()
    username = serializers.CharField()
    email = serializers.EmailField()
    first_name = serializers.CharField()
    last_name = serializers.CharField()
    phone = serializers.CharField()
    role = serializers.CharField()
    is_active = serializers.BooleanField()
    is_superuser = serializers.BooleanField()
    access_token = serializers.CharField()
    refresh_token = serializers.CharField()

