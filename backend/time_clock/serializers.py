from rest_framework import serializers
from django.contrib.auth import get_user_model
from django.utils import timezone
from django.core.exceptions import ValidationError as DjangoValidationError
from time_clock.models import ClockEntry

User = get_user_model()

class ClockEntrySerializer(serializers.ModelSerializer):
    class Meta:
        model = ClockEntry
        fields = ["id", "user", "type", "timestamp", "note"]
        read_only_fields = ["id"]
        extra_kwargs = {
            "user": {"required": False}
        }

    def to_internal_value(self, data):
        request = self.context.get("request")
        # If user is not provided and we have a request, use the current user
        if "user" not in data and request and hasattr(request, "user"):
            data = dict(data)  # Make a copy to avoid modifying the original
            data["user"] = request.user.id
        return super().to_internal_value(data)

    def to_representation(self, instance):
        data = super().to_representation(instance)
        if data.get("user") is not None:
            data["user"] = str(data["user"])
        if data.get("id") is not None:
            data["id"] = str(data["id"])
        return data

    def validate(self, attrs):
        request = self.context.get("request")
        if not request:
            return attrs

        if "user" not in attrs:
            attrs["user"] = request.user

        role = getattr(request.user, "role", "EMPLOYEE")
        is_superuser = bool(getattr(request.user, "is_superuser", False))
        
        target_user = attrs.get('user')
        
        if role == "EMPLOYEE" and not is_superuser:
            if target_user != request.user:
                raise serializers.ValidationError({"user": "Vous ne pouvez pointer que pour vous-même."})
            attrs.pop("timestamp", None)

        return attrs

    def create(self, validated_data):
        is_superuser = bool(getattr(self.context.get("request").user, "is_superuser", False))
        
        try:
            instance = ClockEntry(**validated_data)
            instance.save(skip_validation=is_superuser)
            return instance
        except DjangoValidationError as e:
            raise serializers.ValidationError(e.message_dict or {"detail": e.messages})

class ClockEntryUpdateSerializer(serializers.ModelSerializer):
    timestamp = serializers.DateTimeField(required=False)

    class Meta:
        model = ClockEntry
        fields = ["id", "user", "type", "timestamp", "note"]
        read_only_fields = ["id", "user"]

    def to_representation(self, instance):
        data = super().to_representation(instance)
        if data.get("user") is not None:
            data["user"] = str(data["user"])
        if data.get("id") is not None:
            data["id"] = str(data["id"])
        return data

    def validate(self, attrs):
        request = self.context["request"]
        role = getattr(request.user, "role", "EMPLOYEE")
        is_superuser = bool(getattr(request.user, "is_superuser", False))

        if role == "EMPLOYEE" and not is_superuser:
            forbidden = set(attrs.keys()) - {"note"}
            if forbidden:
                raise serializers.ValidationError(
                    {k: "Employees cannot modify this field." for k in forbidden}
                )
        return attrs

    def update(self, instance, validated_attrs):
        for k, v in validated_attrs.items():
            setattr(instance, k, v)
        try:
            instance.save(skip_validation=True)
        except DjangoValidationError as e:
            raise serializers.ValidationError(e.message_dict or {"detail": e.messages})
        return instance