from django.db import models
from django.conf import settings
from django.core.exceptions import ValidationError
import uuid


class Team(models.Model):
    """
    Team model for organizing users into teams.
    Each team has a manager who must have MANAGER role.
    """
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    name = models.CharField(max_length=255)
    description = models.TextField()
    manager = models.ForeignKey(
        settings.AUTH_USER_MODEL, 
        on_delete=models.PROTECT, 
        related_name='managed_teams'
    )
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    
    class Meta:
        ordering = ['name']
    
    def clean(self):
        """Validate that manager has MANAGER role and is not already referent of another team"""
        if self.manager:
            if self.manager.role != 'MANAGER' and self.manager.role != 'ADMIN':
                raise ValidationError("Team manager must have MANAGER role.")
            
            existing_team_query = Team.objects.filter(manager=self.manager)
            if self.pk:
                existing_team_query = existing_team_query.exclude(pk=self.pk)
            
            if existing_team_query.exists():
                existing_team = existing_team_query.first()
                raise ValidationError(
                    f"Ce manager est déjà le référent de l'équipe '{existing_team.name}'. "
                    f"Un manager ne peut être référent que d'une seule équipe."
                )
    
    def save(self, *args, **kwargs):
        """Override save to run validation"""
        self.full_clean()
        super().save(*args, **kwargs)
    
    def __str__(self):
        return f"{self.name} (Manager: {self.manager.first_name} {self.manager.last_name})"


class TeamMembership(models.Model):
    """
    Many-to-many relationship between Teams and Users.
    Tracks when users joined teams.
    """
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    team = models.ForeignKey(Team, on_delete=models.CASCADE, related_name='memberships')
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='team_memberships')
    joined_at = models.DateTimeField(auto_now_add=True)
    
    class Meta:
        unique_together = ['team', 'user']
        ordering = ['-joined_at']
    
    def __str__(self):
        return f"{self.user.first_name} {self.user.last_name} in {self.team.name}"
