from django.db import models
from django.core.exceptions import ValidationError
from django.conf import settings
import uuid


class ClockEntry(models.Model):
    """
    Clock entry model for tracking employee clock in/out times.
    Validates that users cannot clock in if already clocked in.
    """
    CLOCK_TYPE_CHOICES = [
        ('IN', 'Clock In'),
        ('OUT', 'Clock Out'),
    ]
    
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE)
    type = models.CharField(max_length=3, choices=CLOCK_TYPE_CHOICES)
    timestamp = models.DateTimeField(auto_now_add=False, default=None, null=True, blank=True)
    note = models.CharField(max_length=255, blank=True, null=True)
    
    class Meta:
        ordering = ['-timestamp'] 
        constraints = [
            models.UniqueConstraint(
                fields=['user', 'timestamp'],
                name='unique_user_timestamp'
            )
        ]
        
    def clean(self):
        """
        Validate clock entry rules:
        - Cannot clock IN if already clocked in
        - Cannot clock OUT if not clocked in
        """
        if not self.user_id:
            return 

        latest_entry = (
            ClockEntry.objects
            .filter(user=self.user)
            .exclude(pk=self.pk)
            .first()
        )

        if self.type == 'OUT':
            if latest_entry is None or latest_entry.type == 'OUT':
                raise ValidationError("User is not clocked in. Must clock in first.")

        elif self.type == 'IN':
            if latest_entry and latest_entry.type == 'IN':
                raise ValidationError("User is already clocked in. Must clock out first.")   

    
    def save(self, *args, **kwargs):
        """Override save to run validation and set timestamp if not provided"""
        skip_validation = kwargs.pop('skip_validation', False)
        
        if not self.timestamp:
            from django.utils import timezone
            self.timestamp = timezone.now()
        
        if not skip_validation:
            self.full_clean()
        
        super().save(*args, **kwargs)
    
    def __str__(self):
        return f"{self.user} - {self.type} at {self.timestamp.strftime('%Y-%m-%d %H:%M')}"
