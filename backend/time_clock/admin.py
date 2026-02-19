from django.contrib import admin
from .models import ClockEntry


@admin.register(ClockEntry)
class ClockEntryAdmin(admin.ModelAdmin):
    """
    Admin interface for ClockEntry model.
    Shows clock entries with user, type, and timestamp.
    """
    # Fields to display in the list
    list_display = ('user', 'type', 'timestamp', 'note')
    
    # Fields that can be searched
    search_fields = ('user__email', 'user__first_name', 'user__last_name', 'note')
    
    # Filters in the right sidebar
    list_filter = ('type', 'timestamp', 'user__role')
    
    # Read-only fields (timestamp auto-generated)
    readonly_fields = ('timestamp',)
    
    # Default ordering (most recent first)
    ordering = ('-timestamp',)
