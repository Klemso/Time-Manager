from datetime import datetime, timedelta
from django.utils import timezone
from django.db.models import Q
from rest_framework import viewsets, status
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from rest_framework.exceptions import PermissionDenied, ValidationError
from django.db import IntegrityError

from django.contrib.auth import get_user_model

from time_clock.models import ClockEntry
from .serializers import ClockEntrySerializer, ClockEntryUpdateSerializer
from .permissions import IsAuthenticatedJWT, CanViewClockEntry, CanDeleteClockEntry

from team_manager.models import Team, TeamMembership

from drf_spectacular.utils import extend_schema, OpenApiParameter, OpenApiTypes

User = get_user_model()

def _parse_date(date_str):
    try:
        return datetime.fromisoformat(date_str).date()
    except Exception:
        raise ValidationError({"detail": f"Invalid date format: {date_str}. Use YYYY-MM-DD."})

def _month_window(now):
    start = now.replace(day=1, hour=0, minute=0, second=0, microsecond=0)
    return start, now

class TimeClockViewSet(viewsets.ModelViewSet):
    """
    list: List entries within window (default = current month). Filters: start, end, user, team.
    create: Create IN/OUT (employees for self; managers for team members; superuser any).
    retrieve: Get single entry (RBAC enforced).
    partial_update: Employees may update 'note' only; managers/superusers may update 'note' and 'timestamp' (+ 'type' if valid).
    destroy: Only manager or superuser.
    """
    queryset = ClockEntry.objects.select_related("user").all().order_by("-timestamp")
    serializer_class = ClockEntrySerializer
    permission_classes = [IsAuthenticatedJWT, CanViewClockEntry, CanDeleteClockEntry]
    pagination_class = None
    http_method_names = ["get", "post", "patch", "delete"]


    def _is_user_in_team_managed_by(self, manager, user_id, team_id):
        try:
            team = Team.objects.get(pk=team_id, manager=manager)
        except Team.DoesNotExist:
            return False
        return TeamMembership.objects.filter(team=team, user_id=user_id).exists()

    def _is_user_in_any_team_managed_by(self, manager, user_id):
        return TeamMembership.objects.filter(
            team__manager=manager, user_id=user_id
        ).exists()

    def _is_user_in_any_team_managed_by(self, manager, user_id):
        return TeamMembership.objects.filter(team__manager=manager, user_id=user_id).exists()


    def get_serializer_class(self):
        if self.action in ("partial_update",):
            return ClockEntryUpdateSerializer
        return ClockEntrySerializer

    @extend_schema(
        parameters=[
            OpenApiParameter(name="start", location=OpenApiParameter.QUERY, required=False, type=OpenApiTypes.DATE, description="Start date (YYYY-MM-DD)"),
            OpenApiParameter(name="end",   location=OpenApiParameter.QUERY, required=False, type=OpenApiTypes.DATE, description="End date (YYYY-MM-DD)"),
            OpenApiParameter(name="user",  location=OpenApiParameter.QUERY, required=False, type=OpenApiTypes.STR,  description="User ID to filter"),
            OpenApiParameter(name="team",  location=OpenApiParameter.QUERY, required=False, type=OpenApiTypes.STR,  description="Team ID to filter"),
        ]
    )
    def list(self, request, *args, **kwargs):
        user = request.user
        role = getattr(user, "role", "EMPLOYEE")
        is_super = bool(getattr(user, "is_superuser", False))
        
        print(f"[TimeClockViewSet.list] User: {user.id if user else 'NONE'}, Role: {role}, IsSuperuser: {is_super}")

        start_qs = request.query_params.get("start")
        end_qs = request.query_params.get("end")
        now = timezone.now()
        if start_qs and end_qs:
            start_date = _parse_date(start_qs)
            end_date = _parse_date(end_qs)
            start_dt = timezone.make_aware(datetime.combine(start_date, datetime.min.time()))
            end_dt = timezone.make_aware(datetime.combine(end_date, datetime.max.time()))
        else:
            start_dt, end_dt = _month_window(now)

        qs = self.queryset.filter(
            timestamp__gte=start_dt,
            timestamp__lte=end_dt,
            user__is_active=True,
        )
        
        print(f"[TimeClockViewSet.list] After date filter: {qs.count()} entries")

        user_param = request.query_params.get("user") or kwargs.get("user_id")
        team_param = request.query_params.get("team")
        
        print(f"[TimeClockViewSet.list] user_param={user_param}, team_param={team_param}, authenticated_user={user.id}")

        if is_super or role == "ADMIN":
            if user_param:
                qs = qs.filter(user_id=user_param)
                print(f"[TimeClockViewSet.list] Superuser filtered by user {user_param}: {qs.count()} entries")
            if team_param:
                member_ids = TeamMembership.objects.filter(
                    team_id=team_param,
                    user__is_active=True,
                ).values_list("user_id", flat=True)
                qs = qs.filter(user_id__in=member_ids)
                print(f"[TimeClockViewSet.list] Superuser filtered by team {team_param}: {qs.count()} entries")
        
        elif role == "MANAGER":
            if user_param:
                # Allow managers to view their own entries first
                if str(user.id) == str(user_param):
                    qs = qs.filter(user_id=user_param)
                    print(f"[TimeClockViewSet.list] Manager viewing OWN entries: {qs.count()} entries")
                else:
                    # Check if the requested user is in the manager's team(s)
                    managed_team_ids = user.managed_teams.values_list("id", flat=True)
                    is_in_team = TeamMembership.objects.filter(
                        user_id=user_param,
                        team_id__in=managed_team_ids,
                        user__is_active=True
                    ).exists()
                    if not is_in_team:
                        raise PermissionDenied("Managers can only view entries from their team members.")
                    qs = qs.filter(user_id=user_param)
                    print(f"[TimeClockViewSet.list] Manager filtered by user {user_param}: {qs.count()} entries")
            elif team_param:
                if str(user.managed_teams.filter(id=team_param).first().id if user.managed_teams.filter(id=team_param).exists() else None) != team_param:
                    raise PermissionDenied("Managers can only view their own teams.")
                member_ids = TeamMembership.objects.filter(
                    team_id=team_param,
                    user__is_active=True,
                ).values_list("user_id", flat=True)
                qs = qs.filter(user_id__in=member_ids)
                print(f"[TimeClockViewSet.list] Manager filtered by team {team_param}: {qs.count()} entries")
            else:
                qs = qs.filter(user=user)
                print(f"[TimeClockViewSet.list] Manager ({user.id}) viewing OWN entries: {qs.count()} entries")

        else:
            # CORRECTION ICI : Comparaison insensible à la casse et normalisée
            if user_param:
                # On nettoie les ID pour être sûr de comparer la même chose
                param_id = str(user_param).strip().lower()
                current_user_id = str(user.id).strip().lower()
                
                if param_id != current_user_id:
                    raise PermissionDenied("Employees can only view their own entries.")
            
            qs = qs.filter(user=user)
            print(f"[TimeClockViewSet.list] Employee ({user.id}) final filter: {qs.count()} entries")

        page = self.paginate_queryset(qs)
        serializer = self.get_serializer(page or qs, many=True)
        if page is not None:
            return self.get_paginated_response(serializer.data)
        return Response(serializer.data)

    def create(self, request, *args, **kwargs):
        role = getattr(request.user, "role", "EMPLOYEE")
        is_super = bool(getattr(request.user, "is_superuser", False))

        serializer = self.get_serializer(data=request.data)
        serializer.context["request"] = request
        serializer.is_valid(raise_exception=True)

        # Vérifier permissions pour managers seulement (sauf pour eux-mêmes)
        if role == "MANAGER" and not is_super:
            target_user = serializer.validated_data.get("user")
            # Managers can create entries for themselves OR for their team members
            if target_user and target_user.id != request.user.id:
                if not self._is_user_in_any_team_managed_by(request.user, target_user.id):
                    raise PermissionDenied("Managers can only create entries for their team members.")

        try:
            self.perform_create(serializer)
        except IntegrityError:
            return Response(
                {"detail": "Duplicate entry at the same timestamp is not allowed."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        return Response(serializer.data, status=status.HTTP_201_CREATED)

    def perform_create(self, serializer):
        # Laisser le serializer gérer - il injecte request.user si besoin
        serializer.save()

    def retrieve(self, request, *args, **kwargs):
        obj = self.get_object()
        self.check_object_permissions(request, obj)
        serializer = self.get_serializer(obj)
        return Response(serializer.data)

    def partial_update(self, request, *args, **kwargs):
        obj = self.get_object()
        self.check_object_permissions(request, obj)
        serializer = self.get_serializer(obj, data=request.data, partial=True)
        serializer.context["request"] = request
        serializer.is_valid(raise_exception=True)
        try:
            self.perform_update(serializer)
        except IntegrityError:
            return Response(
                {"detail": "Duplicate entry at the same timestamp is not allowed."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        return Response(serializer.data, status=status.HTTP_200_OK)


    def destroy(self, request, *args, **kwargs):
        obj = self.get_object()
        self.check_object_permissions(request, obj) 
        obj.delete()
        return Response(status=status.HTTP_204_NO_CONTENT)
