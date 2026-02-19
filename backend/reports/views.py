from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from rest_framework.exceptions import PermissionDenied
from rest_framework import status
from datetime import datetime
from django.contrib.auth import get_user_model
from time_clock.models import ClockEntry
from team_manager.models import Team, TeamMembership
from .utils import (
    calculate_work_hours, 
    filter_entries_by_period, 
    calculate_daily_history,
    get_week_range,
    get_month_range
)

User = get_user_model()

class PersonalKPIView(APIView):
    permission_classes = [IsAuthenticated]
    
    def get(self, request):
        user = request.user
        period = request.query_params.get('period', 'week')
        date_str = request.query_params.get('date', None)
        
        if period not in ['week', 'month']:
            return Response({'error': 'Invalid period'}, status=status.HTTP_400_BAD_REQUEST)
        
        reference_date = None
        if date_str:
            try:
                reference_date = datetime.fromisoformat(date_str).date()
            except (ValueError, TypeError):
                return Response({'error': 'Invalid date'}, status=status.HTTP_400_BAD_REQUEST)
        
        entries = ClockEntry.objects.filter(user=user)
        entries = filter_entries_by_period(entries, period, reference_date)
        
        hours_data = calculate_work_hours(entries)
        
        if period == 'week':
            start, end = get_week_range(reference_date)
        else:
            start, end = get_month_range(reference_date)
        history = calculate_daily_history(entries, start, end)

        entries_list = entries.order_by('-timestamp').values('id', 'type', 'timestamp', 'note')
        entries_data = [
            {
                'id': str(entry['id']),
                'type': entry['type'],
                'timestamp': entry['timestamp'].isoformat(),
                'note': entry['note'] or '',
            }
            for entry in entries_list
        ]
        
        return Response({
            'user': {'id': str(user.id), 'username': user.username, 'email': user.email, 'role': user.role},
            'period': period,
            'kpi': {
                'total_hours': hours_data['total_hours'],
                'total_minutes': hours_data['total_minutes'],
                'days_worked': hours_data['days_worked'],
                'entries_count': hours_data['entries_count'],
                'average_hours_per_day': round(hours_data['total_hours'] / hours_data['days_worked'], 2) if hours_data['days_worked'] > 0 else 0,
                'lateness_rate': hours_data['lateness_rate'],
                'entries': entries_data,
                'history': history,
            }
        })


class TeamKPIView(APIView):
    permission_classes = [IsAuthenticated]
    
    def get(self, request):
        user = request.user
        period = request.query_params.get('period', 'week')
        date_str = request.query_params.get('date', None)
        team_id = request.query_params.get('team_id', None)
        
        
        if period not in ['week', 'month']:
            return Response({'error': 'Invalid period'}, status=status.HTTP_400_BAD_REQUEST)
        
        reference_date = None
        if date_str:
            try:
                reference_date = datetime.fromisoformat(date_str).date()
            except (ValueError, TypeError):
                return Response({'error': 'Invalid date format'}, status=status.HTTP_400_BAD_REQUEST)

        team = None
        team_members = []
        is_global = False

        if team_id:
            if not user.is_superuser and user.role not in ['ADMIN']:
                try:
                    team = Team.objects.get(id=team_id)
                    is_member = TeamMembership.objects.filter(team=team, user=user).exists()
                    is_manager = (team.manager == user)

                    if not (is_member or is_manager):
                        raise PermissionDenied("You are not a member of this team")

                except Team.DoesNotExist:
                     raise PermissionDenied("Team not found")
            else:
                try:
                    team = Team.objects.get(id=team_id)
                except Team.DoesNotExist:
                    return Response({'error': 'Team not found'}, status=404)
            
            memberships = TeamMembership.objects.filter(team=team).select_related('user')
            team_members = [m.user for m in memberships]

        elif user.is_superuser:
            is_global = True
            team_members = User.objects.filter(is_active=True)
        
        else:
            from django.db.models import Q
            try:
                team = Team.objects.filter(
                    Q(manager=user) | Q(memberships__user=user)
                ).distinct().first()
                
                if not team:
                    raise PermissionDenied("You are not a member of any team")
                    
                memberships = TeamMembership.objects.filter(team=team).select_related('user')
                team_members = [m.user for m in memberships]
            except Team.DoesNotExist:
                raise PermissionDenied("You are not a member of any team")

        if team and not is_global and team.manager:
             if team.manager not in team_members:
                  team_members.append(team.manager)

        if period == 'week':
            start_date, end_date = get_week_range(reference_date)
        else:
            start_date, end_date = get_month_range(reference_date)

        entries = ClockEntry.objects.filter(
            user__in=team_members,
            timestamp__date__gte=start_date,
            timestamp__date__lte=end_date
        )
        
        hours_data = calculate_work_hours(entries)
        
        history = calculate_daily_history(entries, start_date, end_date)
        
        members_data = []
        for member in team_members:
            member_entries = entries.filter(user=member)
            member_hours = calculate_work_hours(member_entries)
            members_data.append({
                'user_id': str(member.id),
                'username': member.username,
                'email': member.email,
                'first_name': member.first_name,
                'last_name': member.last_name,
                'total_hours': member_hours['total_hours'],
                'total_minutes': member_hours['total_minutes'],
                'days_worked': member_hours['days_worked'],
                'entries_count': member_hours['entries_count'],
                'lateness_rate': member_hours['lateness_rate'],
            })
        
        members_data.sort(key=lambda x: x['total_hours'], reverse=True)
        
        total_member_hours = sum(m['total_hours'] for m in members_data)
        count = len(team_members)
        avg_hours = round(total_member_hours / count, 2) if count > 0 else 0
        
        response_data = {
            'period': period,
            'is_global': is_global,
            'team': {
                'id': str(team.id) if team else 'global',
                'name': team.name if team else 'Global Company Stats',
                'manager_username': team.manager.username if team and team.manager else '',
                'manager_first_name': team.manager.first_name if team and team.manager else '',
                'manager_last_name': team.manager.last_name if team and team.manager else '',
                'description': team.description if team else '',
            },
            'kpi': {
                'team_members_count': count,
                'total_hours': hours_data['total_hours'],
                'average_hours_per_member': avg_hours,
                'lateness_rate': hours_data['lateness_rate'],
                'members': members_data,
                'history': history,
            }
        }
        
        return Response(response_data, status=status.HTTP_200_OK)