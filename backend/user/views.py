from rest_framework import generics, status
from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.exceptions import PermissionDenied
from rest_framework_simplejwt.tokens import RefreshToken
from rest_framework_simplejwt.views import TokenRefreshView
from rest_framework_simplejwt.exceptions import TokenError, InvalidToken
from django.contrib.auth import get_user_model, authenticate
from django.shortcuts import get_object_or_404
from django.core.exceptions import ValidationError

from .serializers import (
    UserSerializer,
    UserCreateSerializer,
    UserLoginSerializer,
    UserUpdateSerializer,
)
from .permissions import (
    IsManagerOrSuperuser,
    EmployeeOwnsObject,
)
from .utils import (
    check_manager_or_superuser_permission,
    get_user_role,
    format_user_basic_info,
    can_assign_role,
)

User = get_user_model()


class UsersView(APIView):
    """
    GET /users         -> list ACTIVE users (MANAGER or superuser)
    POST /users        -> create user (MANAGER or superuser)
    """
    permission_classes = [IsAuthenticated]

    def get(self, request):
        check_manager_or_superuser_permission(request.user, "list users")
        queryset = User.objects.all().order_by('date_joined')
        data = UserSerializer(queryset, many=True).data
        return Response({
            'message': "Users retrieved successfully.",
            'count': len(data),
            'users': data
        }, status=status.HTTP_200_OK)

    def post(self, request):
        check_manager_or_superuser_permission(request.user, "create users")

        serializer = UserCreateSerializer(data=request.data)
        if not serializer.is_valid():
            errors = serializer.errors
            error_message = "Erreur de validation."

            if 'phone' in errors:
                error_message = errors['phone'][0]
            elif 'email' in errors:
                error_message = errors['email'][0]
            elif errors:
                first_key = next(iter(errors))
                if isinstance(errors[first_key], list):
                    error_message = errors[first_key][0]
                else:
                    error_message = str(errors[first_key])

            return Response({"message": error_message}, status=status.HTTP_400_BAD_REQUEST)

        if not can_assign_role(request.user):
            raise PermissionDenied("You are not allowed to assign roles.")

        user = serializer.save()
        return Response({
            'message': "User created successfully.",
            'user': UserSerializer(user).data
        }, status=status.HTTP_201_CREATED)


class UserLoginView(APIView):
    """
    POST /users/login/
    Email + password login; only active users may log in.
    """
    permission_classes = [AllowAny]

    def post(self, request):
        serializer = UserLoginSerializer(data=request.data)
        if not serializer.is_valid():
            return Response({"error": serializer.errors}, status=status.HTTP_400_BAD_REQUEST)

        email = serializer.validated_data['email']
        password = serializer.validated_data['password']

        try:
            user_obj = User.objects.get(email=email)
        except User.DoesNotExist:
            return Response({"error": "Invalid email or password."}, status=status.HTTP_401_UNAUTHORIZED)

        user = authenticate(request, username=user_obj.username, password=password)
        if user is None or not user.is_active:
            return Response({"error": "Invalid email or password."}, status=status.HTTP_401_UNAUTHORIZED)

        refresh = RefreshToken.for_user(user)
        refresh_token_str = str(refresh)
        access_token_str = str(refresh.access_token)
        
        response_data = {
            'message': "Login successful.",
            'user': UserSerializer(user).data,
            'tokens': {
                'refresh': refresh_token_str,
                'access': access_token_str,
            }
        }
        
        response = Response(response_data, status=status.HTTP_200_OK)
        
        client_platform = request.headers.get('X-Client-Platform', 'web')
        
        if client_platform == 'web':
            response.set_cookie(
                key='refresh_token',
                value=refresh_token_str,
                httponly=True,
                secure=False, 
                samesite='Lax',
                max_age=7 * 24 * 60 * 60 
            )
            
            del response_data['tokens']['refresh']
        
        return response
    
class UserLogoutView(APIView):
    """
    POST /users/logout/
    Sert principalement à supprimer le cookie httpOnly pour les utilisateurs Web.
    Pour le mobile, la suppression est gérée côté client, mais cet endpoint
    reste utile pour invalider le token côté serveur si le blacklisting est activé.
    """
    permission_classes = [AllowAny]

    def post(self, request):
        response = Response({"message": "Logout successful."}, status=status.HTTP_200_OK)
        response.delete_cookie('refresh_token')
        
        return response
           
            
class UserDetailView(APIView):
    """
    GET /users/<uuid:user_id>/
    PUT /users/<uuid:user_id>/
    DELETE /users/<uuid:user_id>/   -> soft delete (set is_active=False)
    EMPLOYEE: only self
    MANAGER/superuser: any
    """
    permission_classes = [IsAuthenticated, EmployeeOwnsObject]

    def get_object(self, user_id):
        return get_object_or_404(User, id=user_id)

    def get(self, request, user_id):
        user = self.get_object(user_id)
        data = UserSerializer(user).data
        return Response({'message': "User retrieved successfully.", 'user': data}, status=status.HTTP_200_OK)

    def put(self, request, user_id):
        user_obj = self.get_object(user_id)

        serializer = UserUpdateSerializer(user_obj, data=request.data, partial=True)
        if not serializer.is_valid():
            errors = serializer.errors
            error_message = "Erreur de validation."

            if 'phone' in errors:
                error_message = errors['phone'][0]
            elif 'email' in errors:
                error_message = errors['email'][0]
            elif errors:
                first_key = next(iter(errors))
                if isinstance(errors[first_key], list):
                    error_message = errors[first_key][0]
                else:
                    error_message = str(errors[first_key])

            return Response({"message": error_message}, status=status.HTTP_400_BAD_REQUEST)

        if 'role' in request.data:
            if not (request.user.is_superuser or getattr(request.user, 'role', None) in ['MANAGER', 'ADMIN']):
                return Response({"message": "You cannot change roles."}, status=status.HTTP_403_FORBIDDEN)

        try:
            updated_user = serializer.save()
        except ValidationError as e:
            error_message = e.message if hasattr(e, 'message') else str(e.messages[0]) if hasattr(e, 'messages') else str(e)
            return Response(
                {"message": error_message},
                status=status.HTTP_409_CONFLICT
            )
        
        return Response({
            'message': "User updated successfully.",
            'user': UserSerializer(updated_user).data
        }, status=status.HTTP_200_OK)

    def delete(self, request, user_id):
        user_obj = self.get_object(user_id)

        if not user_obj.is_active:
            return Response({"message": "User already inactive.", "user": UserSerializer(user_obj).data},
                            status=status.HTTP_200_OK)

        try:
            user_obj.is_active = False
            user_obj.save(update_fields=['is_active'])
        except ValidationError as e:
            error_message = e.message if hasattr(e, 'message') else str(e.messages[0]) if hasattr(e, 'messages') else str(e)
            return Response(
                {"message": error_message},
                status=status.HTTP_409_CONFLICT
            )

        return Response({
            'message': "User deactivated successfully.",
            'deleted_user': format_user_basic_info(user_obj),
            'deleted_by_role': 'superuser' if request.user.is_superuser else getattr(request.user, 'role', 'EMPLOYEE')
        }, status=status.HTTP_200_OK)


class ManagersListView(APIView):
    """
    GET /users/managers/
    Returns only managers. Only for MANAGER or superuser.
    """
    permission_classes = [IsAuthenticated, IsManagerOrSuperuser]

    def get(self, request):
        managers = User.objects.filter(role='MANAGER', is_active=True).order_by('date_joined')
        data = UserSerializer(managers, many=True).data
        return Response({
            'message': "Managers retrieved successfully.",
            'count': len(data),
            'users': data
        }, status=status.HTTP_200_OK)


class ReactivateUserView(APIView):
    """
    POST /users/<uuid:user_id>/reactivate
    Only MANAGER or superuser.
    """
    permission_classes = [IsAuthenticated, IsManagerOrSuperuser]

    def post(self, request, user_id):
        user_obj = get_object_or_404(User, id=user_id)
        if user_obj.is_active:
            return Response({"message": "User is already active.", "user": UserSerializer(user_obj).data},
                            status=status.HTTP_200_OK)
        user_obj.is_active = True
        user_obj.save(update_fields=['is_active'])
        return Response({
            'message': "User reactivated successfully.",
            'user': UserSerializer(user_obj).data
        }, status=status.HTTP_200_OK)


class CustomTokenRefreshView(TokenRefreshView):
    """
    Custom Refresh View that checks cookies for the refresh token
    if it's missing from the request body (for Web clients).
    Handles token rotation by updating the httpOnly cookie.
    """
    def post(self, request, *args, **kwargs):
        if 'refresh' not in request.data and 'refresh_token' in request.COOKIES:
            mutable_data = request.data.copy()
            mutable_data['refresh'] = request.COOKIES.get('refresh_token')
            serializer = self.get_serializer(data=mutable_data)
        else:
            serializer = self.get_serializer(data=request.data)
        
        try:
            serializer.is_valid(raise_exception=True)
        except TokenError as e:
            raise InvalidToken(e.args[0])
        
        token_data = serializer.validated_data
        response = Response({'access': token_data['access']}, status=status.HTTP_200_OK)
        
        if 'refresh' in token_data:
            response.set_cookie(
                key='refresh_token',
                value=token_data['refresh'],
                httponly=True,
                secure=False, 
                samesite='Lax',
                max_age=7 * 24 * 60 * 60 
            )
        
        return response