from rest_framework.permissions import BasePermission, SAFE_METHODS

class IsTeamManagerOrSuperuser(BasePermission):
    """
    - SAFE methods: any authenticated user can read (queryset trims what they see).
    - POST: only users with MANAGER role or superuser can create.
    - PUT/PATCH: any MANAGER or superuser can update any team.
    - DELETE: only that team's manager or superuser.
    """
    message = "You don't have permission to perform this action."

    def has_permission(self, request, view):
        if request.method in SAFE_METHODS:
            return request.user and request.user.is_authenticated
        if request.method == 'POST':
            return (
                request.user
                and request.user.is_authenticated
                and (getattr(request.user, "is_superuser", False) or getattr(request.user, "role", "") == "MANAGER" or getattr(request.user, "role", "") == "ADMIN")
            )
        return request.user and request.user.is_authenticated

    def has_object_permission(self, request, view, obj):
        if request.method in SAFE_METHODS:
            return True
        if getattr(request.user, "is_superuser", False):
            return True
        if request.method in ('PUT', 'PATCH'):
            return getattr(request.user, "role", "") == "MANAGER" or getattr(request.user, "role", "") == "ADMIN"
        if request.method == 'DELETE':
            return (
                getattr(request.user, "is_superuser", False)
                or getattr(request.user, "role", "") == "ADMIN"
                or obj.manager_id == getattr(request.user, "id", None)
            )
        return False

