from django.contrib import admin
from .models import Team, TeamMembership


class TeamMembershipInline(admin.TabularInline):
    """Inline display of team members within Team admin"""
    model = TeamMembership
    extra = 1
    readonly_fields = ('joined_at',)


@admin.register(Team)
class TeamAdmin(admin.ModelAdmin):
    """
    Admin interface for Team model.
    Shows team details with inline member management.
    """
    list_display = ('name', 'manager', 'member_count', 'created_at')
    search_fields = ('name', 'description', 'manager__email')
    list_filter = ('created_at', 'manager')
    readonly_fields = ('created_at', 'updated_at')
    inlines = [TeamMembershipInline]
    
    def member_count(self, obj):
        """Show number of team members"""
        return obj.memberships.count()
    member_count.short_description = 'Members'


@admin.register(TeamMembership)
class TeamMembershipAdmin(admin.ModelAdmin):
    """
    Admin interface for TeamMembership model.
    Shows team memberships with user and team details.
    """
    list_display = ('user', 'team', 'joined_at')
    search_fields = ('user__email', 'user__first_name', 'user__last_name', 'team__name')
    list_filter = ('joined_at', 'team')
    readonly_fields = ('joined_at',)
