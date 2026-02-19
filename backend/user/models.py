from django.contrib.auth.models import AbstractUser
from django.db import models
from django.core.exceptions import ValidationError
from django.apps import apps
import uuid

class User(AbstractUser):
    ROLE_CHOICES = [
        ('EMPLOYEE', 'Employee'),
        ('MANAGER', 'Manager'),
        ('ADMIN', 'Admin'),
    ]
    
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    email = models.EmailField(
        unique=True,
        error_messages={'unique': "Un utilisateur avec cet email existe déjà."}
    )
    phone = models.CharField(
        max_length=255,
        unique=True,
        error_messages={'unique': "Un utilisateur avec ce numéro de téléphone existe déjà."}
    )  
    role = models.CharField(max_length=10, choices=ROLE_CHOICES, default='EMPLOYEE')
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    
    def __str__(self):
        return f"{self.first_name} {self.last_name} ({self.email})"

    def save(self, *args, **kwargs):
        if self.pk:
            old_instance = User.objects.filter(pk=self.pk).first()
            if old_instance and old_instance.is_active and not self.is_active:
                Team = apps.get_model('team_manager', 'Team')
                if Team.objects.filter(manager=self).exists():
                    raise ValidationError(
                        "Impossible de désactiver cet utilisateur car il est manager référent d'une équipe. "
                        "Veuillez nommer un autre manager avant de procéder."
                    )
                
                TeamMembership = apps.get_model('team_manager', 'TeamMembership')
                TeamMembership.objects.filter(user=self).delete()

        super().save(*args, **kwargs)

    def delete(self, *args, **kwargs):
        Team = apps.get_model('team_manager', 'Team')
        if Team.objects.filter(manager=self).exists():
            raise ValidationError(
                "Impossible de supprimer cet utilisateur car il est manager référent d'une équipe. "
                "Veuillez nommer un autre manager avant de procéder."
            )
        
        super().delete(*args, **kwargs)