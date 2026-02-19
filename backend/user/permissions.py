from rest_framework.permissions import BasePermission, SAFE_METHODS

class IsManagerOrSuperuser(BasePermission):
    def has_permission(self, request, view):
        user = request.user
        if not user or not user.is_authenticated:
            return False
        if getattr(user, 'is_superuser', False):
            return True
        return getattr(user, 'role', None) in ['MANAGER', 'ADMIN']

class IsSelfOrManagerOrSuperuser(BasePermission):
    def has_permission(self, request, view):
        user = request.user
        if not user or not user.is_authenticated:
            return False
        if getattr(user, 'is_superuser', False):
            return True
        if getattr(user, 'role', None) in ['MANAGER', 'ADMIN']:
            return True
        user_id = view.kwargs.get('user_id')
        return str(getattr(user, 'id', '')) == str(user_id)

class EmployeeOwnsObject(BasePermission):
    def has_permission(self, request, view):
        user = request.user
        if not user or not user.is_authenticated:
            return False
        if getattr(user, 'is_superuser', False):
            return True
        role = getattr(user, 'role', None)
        if role in ['MANAGER', 'ADMIN']:
            return True
        user_id = view.kwargs.get('user_id')
        return str(getattr(user, 'id', '')) == str(user_id)