from rest_framework import serializers

from .models import Team, TeamMembership

from django.contrib.auth import get_user_model
from user.serializers import UserSerializer as PublicUserSerializer

User = get_user_model()

class TeamSerializer(serializers.ModelSerializer):
    class Meta:
        model = Team
        fields = ['id', 'name', 'description', 'manager']
        read_only_fields = ['id']

    def validate_manager(self, value):
        if value.role != 'MANAGER' and value.role != 'ADMIN':
            raise serializers.ValidationError("Only users with MANAGER role can be team managers.")
        
        existing_team_query = Team.objects.filter(manager=value)
        if self.instance:
            existing_team_query = existing_team_query.exclude(id=self.instance.id)
        
        if existing_team_query.exists():
            existing_team = existing_team_query.first()
            raise serializers.ValidationError(
                f"Ce manager est déjà le référent de l'équipe '{existing_team.name}'. "
                f"Un manager ne peut être référent que d'une seule équipe."
            )
        
        return value

class TeamWithMembersSerializer(TeamSerializer):
    members = serializers.SerializerMethodField()
    manager = PublicUserSerializer(read_only=True)

    class Meta(TeamSerializer.Meta):
        fields = TeamSerializer.Meta.fields + ['members']

    def get_members(self, obj):
        memberships = getattr(obj, "prefetched_memberships", None)
        if memberships is None:
            memberships = obj.memberships.select_related('user').filter(user__is_active=True)
        users = [m.user for m in memberships if getattr(m.user, "is_active", False)]
        return PublicUserSerializer(users, many=True).data


class TeamMembershipSerializer(serializers.ModelSerializer):
    user = PublicUserSerializer(read_only=True)

    class Meta:
        model = TeamMembership
        fields = ['id', 'team', 'user', 'joined_at']
        read_only_fields = ['id', 'joined_at']
    