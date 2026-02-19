from django.db import IntegrityError
from django.db.models import Prefetch

from django.shortcuts import get_object_or_404
from rest_framework import status
from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from rest_framework.exceptions import PermissionDenied
from .models import Team, TeamMembership
from .serializers import (
    TeamSerializer,
    TeamWithMembersSerializer,
    TeamMembershipSerializer,
)
from .permissions import IsTeamManagerOrSuperuser
from user.models import User


def _is_manager_or_admin(user):
    return getattr(user, "role", "") in ["MANAGER", "ADMIN"]


def _is_manager(user):
    return getattr(user, "role", "") == "MANAGER"


def _ensure_membership(team, user):
    """Ensure the given user is a member of the team."""
    TeamMembership.objects.get_or_create(team=team, user=user)


class TeamListCreateView(APIView):
    """
    GET /teams
      - MANAGER or superuser: list ALL teams with nested members
      - EMPLOYEE: list ONLY their current team with members (single-element list)
    POST /teams
      - create a team
        * MANAGER: manager field optional -> defaults to request.user
        * SUPERUSER: manager field required
        * The manager is also added as a team member
    """
    permission_classes = [IsTeamManagerOrSuperuser]

    def get(self, request):
        user = request.user
        qs = (
            Team.objects.all()
            .select_related("manager")
            .prefetch_related(
                Prefetch(
                   "memberships",
                    queryset=TeamMembership.objects.select_related("user").filter(user__is_active=True),
                )
            )
        )

        if getattr(user, "is_superuser", False) or _is_manager_or_admin(user):
            teams = list(qs)
            for t in teams:
                t.prefetched_memberships = list(
                    t.memberships.select_related("user").filter(user__is_active=True)
                )
            serializer = TeamWithMembersSerializer(teams, many=True, context={"request": request})
            return Response(serializer.data, status=status.HTTP_200_OK)

        membership = (
            TeamMembership.objects
            .filter(user=user)
            .select_related("team", "team__manager")
            .prefetch_related("team__memberships__user")
            .first()
        )
        if not membership:
            return Response([], status=status.HTTP_200_OK)

        team = membership.team
        team.prefetched_memberships = list(
            team.memberships.select_related("user").filter(user__is_active=True)
        )
        
        serializer = TeamWithMembersSerializer(team, context={"request": request})
        return Response([serializer.data], status=status.HTTP_200_OK)

    def post(self, request):
        data = request.data.copy()

        incoming_manager_id = data.get("manager")
        if not incoming_manager_id:
            if getattr(request.user, "is_superuser", False):
                return Response(
                    {"manager": ["This field is required for superusers."]},
                    status=status.HTTP_400_BAD_REQUEST,
                )
            data["manager"] = str(getattr(request.user, "id"))

        if incoming_manager_id:
            try:
                manager_user = User.objects.get(id=incoming_manager_id)
                if not _is_manager(manager_user):
                    return Response(
                        {"manager": ["Only managers can be team managers."]},
                        status=status.HTTP_400_BAD_REQUEST,
                    )
            except User.DoesNotExist:
                return Response(
                    {"manager": ["User not found."]},
                    status=status.HTTP_400_BAD_REQUEST,
                )
        else:
            if not _is_manager(request.user):
                return Response(
                    {"manager": ["Only managers can be team managers. Please provide a manager ID."]},
                    status=status.HTTP_400_BAD_REQUEST,
                )

        serializer = TeamSerializer(data=data, context={"request": request})
        serializer.is_valid(raise_exception=True)
        team = serializer.save()
        
        if team.manager:
            TeamMembership.objects.filter(user=team.manager).exclude(team=team).delete()
            _ensure_membership(team, team.manager)

        return Response(TeamSerializer(team, context={"request": request}).data, status=status.HTTP_201_CREATED)


class TeamDetailView(APIView):
    """
    PUT   /teams/{id}     -> treated as partial update (same behavior)
    DELETE/teams/{id}     -> delete team (team’s manager or superuser only)
    """
    permission_classes = [IsTeamManagerOrSuperuser]

    def get_object(self, id):
        return get_object_or_404(Team, id=id)

    def _update(self, request, id, *, partial=True):
        team = self.get_object(id)
        self.check_object_permissions(request, team)

        prev_manager = team.manager
        
        incoming_manager_id = request.data.get("manager")
        if incoming_manager_id:
            try:
                manager_user = User.objects.get(id=incoming_manager_id)
                if not _is_manager(manager_user):
                    return Response(
                        {"manager": ["Only managers can be team managers."]},
                        status=status.HTTP_400_BAD_REQUEST,
                    )
            except User.DoesNotExist:
                return Response(
                    {"manager": ["User not found."]},
                    status=status.HTTP_400_BAD_REQUEST,
                )
        
        serializer = TeamSerializer(team, data=request.data, partial=partial, context={"request": request})
        serializer.is_valid(raise_exception=True)

        team = serializer.save()

        new_manager = team.manager
        if new_manager and (prev_manager is None or new_manager.id != prev_manager.id):
            TeamMembership.objects.filter(user=new_manager).exclude(team=team).delete()
            _ensure_membership(team, new_manager)

        return Response(TeamSerializer(team, context={"request": request}).data, status=status.HTTP_200_OK)

    def put(self, request, id):
        return self._update(request, id, partial=True)

    def delete(self, request, id):
        team = self.get_object(id)
        self.check_object_permissions(request, team)
        team.delete()
        return Response(status=status.HTTP_204_NO_CONTENT)

class TeamMembersView(APIView):
    """
    POST   /teams/{team_id}/members/    -> add a member (manager or superuser)
            body: {"user_id": "<uuid>"}

    DELETE /teams/{team_id}/members/    -> remove a member (manager or superuser)
            body: {"user_id": "<uuid>"}
    """
    permission_classes = [IsAuthenticated]

    def _ensure_manager_or_superuser(self, request, team):
        is_manager_or_admin = getattr(request.user, "role", "") in ["MANAGER", "ADMIN"]
        
        if not (getattr(request.user, "is_superuser", False) or is_manager_or_admin or request.user == team.manager):
            raise PermissionDenied("Seuls les managers et administrateurs peuvent gérer les membres.")

    def post(self, request, team_id):
        team = get_object_or_404(Team, id=team_id)
        self._ensure_manager_or_superuser(request, team)

        user_id = request.data.get("user_id")
        if not user_id:
            return Response({"error": "user_id is required"}, status=status.HTTP_400_BAD_REQUEST)

        user = get_object_or_404(User, id=user_id)

        if getattr(user, "is_superuser", False) or getattr(user, "role", "") == "ADMIN":
            return Response(
                {"error": "Admins and superusers cannot be team members."},
                status=status.HTTP_400_BAD_REQUEST
            )

        conflicting_team = Team.objects.filter(manager=user).exclude(id=team.id).first()
        if conflicting_team:
            return Response(
                {"error": f"Cet utilisateur est le manager référent de l'équipe '{conflicting_team.name}'. Veuillez d'abord assigner un nouveau manager référent à cette équipe."},
                status=status.HTTP_409_CONFLICT
            )

        existing_membership = TeamMembership.objects.filter(user=user).first()
        if existing_membership and existing_membership.team_id != team.id:
            existing_membership.delete()

        if existing_membership and existing_membership.team_id == team.id:
            return Response(TeamMembershipSerializer(existing_membership).data, status=status.HTTP_200_OK)

        try:
            membership, _created = TeamMembership.objects.get_or_create(team=team, user=user)
        except IntegrityError:
            membership = TeamMembership.objects.get(team=team, user=user)

        return Response(TeamMembershipSerializer(membership).data, status=status.HTTP_201_CREATED)

    def delete(self, request, team_id):
        team = get_object_or_404(Team, id=team_id)
        self._ensure_manager_or_superuser(request, team)

        user_id = request.data.get("user_id")
        if not user_id:
            return Response({"error": "user_id is required"}, status=status.HTTP_400_BAD_REQUEST)

        membership = get_object_or_404(TeamMembership, team=team, user_id=user_id)
        membership.delete()
        return Response(status=status.HTTP_204_NO_CONTENT)

