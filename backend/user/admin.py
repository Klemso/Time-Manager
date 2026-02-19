# Defines admin interface
from django.contrib import admin
from django.contrib.auth.admin import UserAdmin
from .models import User


@admin.register(User)
class CustomUserAdmin(UserAdmin):
    """
    Custom admin interface for User model.
    Adds our custom fields to the admin interface.
    """
    # Fields to display in the user list
    list_display = ('email', 'first_name', 'last_name', 'role', 'is_active', 'created_at')
    
    # Fields that can be searched
    search_fields = ('email', 'first_name', 'last_name')
    
    # Filters in the right sidebar
    list_filter = ('role', 'is_active', 'created_at')
    
    # Add our custom fields to the user form
    fieldsets = UserAdmin.fieldsets + (
        ('Additional Info', {'fields': ('phone', 'role')}),
    )
