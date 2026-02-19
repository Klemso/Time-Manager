"""
User Utility Functions
Reusable helper functions for user management.
"""

from django.contrib.auth import get_user_model
from django.contrib.auth.password_validation import validate_password
from django.core.exceptions import ValidationError as DjangoValidationError
from rest_framework.exceptions import PermissionDenied

User = get_user_model()


def extract_username_from_email(email: str) -> str:
    """
    Extract username from email and ensure uniqueness.
    Example: 'john@test.com' -> 'john' or 'john2' if 'john' already exists
    """
    base_username = email.split('@')[0].lower()
    
    if not User.objects.filter(username=base_username).exists():
        return base_username
    
    counter = 2
    while User.objects.filter(username=f"{base_username}{counter}").exists():
        counter += 1
    
    return f"{base_username}{counter}"


def normalize_email(email: str) -> str:
    """Normalize email to lowercase and strip whitespace"""
    return email.lower().strip()


def validate_user_password(password: str) -> None:
    """Validate password using Django validators. Raises ValidationError if invalid."""
    validate_password(password)


def _is_manager_or_superuser(user) -> bool:
    if getattr(user, 'is_superuser', False):
        return True
    return getattr(user, 'role', None) == 'MANAGER' or getattr(user, 'role', None) == 'ADMIN'


def check_manager_or_superuser_permission(user, action: str = "perform this action") -> None:
    """Check if user is MANAGER or Django superuser. Raises PermissionDenied if not."""
    if not _is_manager_or_superuser(user):
        raise PermissionDenied(f"Only managers and superusers can {action}.")


def is_email_unique(email: str, exclude_user_id=None) -> bool:
    """Check if email is unique. Can exclude a user ID for updates."""
    queryset = User.objects.filter(email=email)
    if exclude_user_id:
        queryset = queryset.exclude(id=exclude_user_id)
    return not queryset.exists()


def get_user_role(user) -> str:
    """Get user role safely, defaults to 'EMPLOYEE'"""
    return getattr(user, 'role', 'EMPLOYEE')


def format_user_basic_info(user) -> dict:
    """Format basic user info for responses (delete operations, logs)"""
    return {
        'id': str(user.id),
        'username': user.username,
        'email': user.email,
        'first_name': user.first_name,
        'last_name': user.last_name,
        'role': user.role,
        'is_active': user.is_active,
    }


def validate_role(role: str) -> bool:
    """Check if role is valid (EMPLOYEE, MANAGER, ADMIN)"""
    return role in ['EMPLOYEE', 'MANAGER', 'ADMIN']


def can_assign_role(requester) -> bool:
    """
    Who can assign roles at all?
    MANAGER and superuser can assign EMPLOYEE or MANAGER.
    """
    return _is_manager_or_superuser(requester)
