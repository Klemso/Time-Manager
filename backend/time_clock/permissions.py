from rest_framework.permissions import BasePermission, SAFE_METHODS

class IsAuthenticatedJWT(BasePermission):
    """
    We rely on DRF default JWT authentication; this permission simply enforces auth.
    """
    def has_permission(self, request, view):
        return bool(request.user and request.user.is_authenticated)


class CanViewClockEntry(BasePermission):
    """
    Object-level: who can see/retrieve entries.
    - Employee: own entries only
    - Manager: any (global read)
    - Superuser: all
    """
    def has_object_permission(self, request, view, obj):
        if getattr(request.user, "is_superuser", False):
            return True
        if getattr(request.user, "role", "EMPLOYEE") == "MANAGER" or getattr(request.user, "role", "EMPLOYEE") == "ADMIN":
            return True
        return obj.user_id == request.user.id


class CanDeleteClockEntry(BasePermission):
    """
    Only manager or superuser can delete.
    """
    def has_object_permission(self, request, view, obj):
        if request.method not in ("DELETE",):
            return True
        if getattr(request.user, "is_superuser", False):
            return True
        return getattr(request.user, "role", "EMPLOYEE") == "MANAGER" or getattr(request.user, "role", "EMPLOYEE") == "ADMIN" 
