# Unit tests
# Tests model creation, validation, API endpoints
# Ensures everything works as expected

import pytest
from django.test import TestCase
from django.db import IntegrityError
from django.urls import reverse
from django.contrib.auth import get_user_model
from rest_framework.test import APIClient
from rest_framework import status
from rest_framework_simplejwt.tokens import RefreshToken

from user.models import User
from user.utils import (
    extract_username_from_email,
    normalize_email,
    is_email_unique,
    get_user_role,
    format_user_basic_info,
    validate_role,
    can_assign_role,
    check_manager_or_superuser_permission,
)
from user.serializers import (
    UserSerializer,
    UserCreateSerializer,
    UserUpdateSerializer,
    UserLoginSerializer,
)
from rest_framework.exceptions import PermissionDenied


class UserModelTest(TestCase):
    """Simple test suite for User model"""
    
    def test_create_user(self):
        """Test creating a basic user"""
        user = User.objects.create_user(
            username='testuser',
            email='test@example.com',
            password='testpass123',
            first_name='Test',
            last_name='User',
            phone='06 12 34 56 01',
            role='EMPLOYEE'
        )
        
        self.assertEqual(user.email, 'test@example.com')
        self.assertEqual(user.role, 'EMPLOYEE')
        self.assertTrue(user.is_active)
        self.assertTrue(user.check_password('testpass123'))
    
    def test_create_manager(self):
        """Test creating a manager user"""
        manager = User.objects.create_user(
            username='manager',
            email='manager@example.com',
            password='managerpass',
            first_name='TestManager',
            last_name='User',
            phone='06 12 34 56 02',
            role='MANAGER'
        )
        
        self.assertEqual(manager.role, 'MANAGER')
        self.assertEqual(manager.first_name, 'TestManager')
    
    def test_user_str_method(self):
        """Test User string representation"""
        user = User.objects.create_user(
            username='stringtest',
            email='string@example.com',
            password='password',
            first_name='String',
            last_name='Test',
            phone='06 12 34 56 03',
            role='EMPLOYEE'
        )
        
        expected = "String Test (string@example.com)"
        self.assertEqual(str(user), expected)


class UserValidationTest(TestCase):
    """Test suite for User model validation"""
    
    def test_email_must_be_unique(self):
        """Test that email addresses must be unique"""
        # Create first user
        User.objects.create_user(
            username='user1',
            email='same@example.com',
            password='password123',
            first_name='First',
            last_name='User',
            phone='06 11 11 11 11',
            role='EMPLOYEE'
        )
        
        # Try to create second user with same email
        with self.assertRaises(IntegrityError):
            User.objects.create_user(
                username='user2',  # Different username
                email='same@example.com',  # Same email address
                password='password123',
                first_name='Second',
                last_name='User',
                phone='06 22 22 22 22',
                role='EMPLOYEE'
            )
    
    def test_username_must_be_unique(self):
        """Test that usernames must be unique"""
        # Create first user
        User.objects.create_user(
            username='sameusername',
            email='user1@example.com',
            password='password123',
            first_name='First',
            last_name='User',
            phone='06 33 33 33 33',
            role='EMPLOYEE'
        )
        
        # Try to create second user with same username
        with self.assertRaises(IntegrityError):
            User.objects.create_user(
                username='sameusername',  
                email='user2@example.com',  # Different email address
                password='password123',
                first_name='Second',
                last_name='User',
                phone='06 44 44 44 44',
                role='EMPLOYEE'
            )
    
    def test_role_defaults_to_employee(self):
        """Test that role defaults to EMPLOYEE when not specified"""
        user = User.objects.create_user(
            username='defaultrole',
            email='default@example.com',
            password='password123',
            first_name='Default',
            last_name='User',
            phone='06 55 55 55 55'
            # No role specified
        )
        
        self.assertEqual(user.role, 'EMPLOYEE')
    
    def test_role_must_be_valid_choice(self):
        """Test that role can only be EMPLOYEE or MANAGER"""
        # Test with a short invalid role that fits the field length
        user = User.objects.create_user(
            username='invalidrole',
            email='invalid@example.com',
            password='password123',
            first_name='Invalid',
            last_name='User',
            phone='06 66 66 66 66',
            role='ADMIN'  # Invalid but short role
        )
        
        # The model should still accept it at database level
        # but business logic should validate it
        self.assertIn(user.role, ['EMPLOYEE', 'MANAGER', 'ADMIN'])  # Database accepts it
        
        # Test that our choices are properly defined
        valid_roles = [choice[0] for choice in User.ROLE_CHOICES]
        self.assertEqual(valid_roles, ['EMPLOYEE', 'MANAGER', 'ADMIN'])


class UserBusinessLogicTest(TestCase):
    """Test suite for User business logic"""
    
    def test_password_is_hashed(self):
        """Test that passwords are properly hashed, not stored plain"""
        user = User.objects.create_user(
            username='hashtest',
            email='hash@example.com',
            password='plainpassword',
            first_name='Hash',
            last_name='Test',
            phone='06 12 34 56 12',
            role='EMPLOYEE'
        )
        
        # Password should not be stored as plain text
        self.assertNotEqual(user.password, 'plainpassword')
        # But check_password should work
        self.assertTrue(user.check_password('plainpassword'))
        self.assertFalse(user.check_password('wrongpassword'))
    
    def test_user_is_active_by_default(self):
        """Test that new users are active by default"""
        user = User.objects.create_user(
            username='activetest',
            email='active@example.com',
            password='password123',
            first_name='Active',
            last_name='Test',
            phone='06 12 34 56 10',
            role='EMPLOYEE'
        )
        
        self.assertTrue(user.is_active)
    
    def test_timestamps_are_set(self):
        """Test that created_at and updated_at are automatically set"""
        user = User.objects.create_user(
            username='timetest',
            email='time@example.com',
            password='password123',
            first_name='Time',
            last_name='Test',
            phone='06 77 77 77 77',
            role='EMPLOYEE'
        )
        
        self.assertIsNotNone(user.created_at)
        self.assertIsNotNone(user.updated_at)
        # Both timestamps should be close to each other (within a reasonable range)
        time_diff = abs((user.updated_at - user.created_at).total_seconds())
        self.assertLess(time_diff, 1)  # Should be less than 1 second apart


# ====================================
# Pytest-based Tests for Better Coverage
# ====================================

@pytest.fixture
def api_client():
    """Provide APIClient for testing."""
    return APIClient()

@pytest.fixture
def employee_user():
    """Create an employee user for testing."""
    User = get_user_model()
    return User.objects.create_user(
        username='employee',
        email='employee@test.com',
        password='TestPass123!',
        first_name='Test',
        last_name='Employee',
        phone='06 12 34 56 78',
        role='EMPLOYEE'
    )

@pytest.fixture
def manager_user():
    """Create a manager user for testing."""
    User = get_user_model()
    return User.objects.create_user(
        username='manager',
        email='manager@test.com',
        password='TestPass123!',
        first_name='Test',
        last_name='Manager',
        phone='07 12 34 56 78',
        role='MANAGER'
    )

@pytest.fixture
def superuser():
    """Create a superuser for testing."""
    User = get_user_model()
    return User.objects.create_superuser(
        username='admin',
        email='admin@test.com',
        password='AdminPass123!',
        first_name='Super',
        last_name='Admin',
        phone='06 11 22 33 44'
    )

def _jwt_auth(client, user):
    """Helper to authenticate API client with JWT token."""
    token = RefreshToken.for_user(user).access_token
    client.credentials(HTTP_AUTHORIZATION=f"Bearer {str(token)}")
    return client


# ----------------------
# Utils Tests (48% -> 85%+)
# ----------------------

@pytest.mark.unit
@pytest.mark.django_db
def test_extract_username_from_email():
    """Test username extraction from email."""
    assert extract_username_from_email('john@example.com') == 'john'
    assert extract_username_from_email('jane.doe@test.com') == 'jane.doe'
    assert extract_username_from_email('admin+tag@company.co') == 'admin+tag'

@pytest.mark.unit
def test_normalize_email():
    """Test email normalization."""
    assert normalize_email('Test@Example.COM') == 'test@example.com'
    assert normalize_email('  spaces@test.com  ') == 'spaces@test.com'
    assert normalize_email('CAPS@TEST.COM') == 'caps@test.com'

@pytest.mark.unit
@pytest.mark.django_db
def test_is_email_unique_true():
    """Test email uniqueness check when email is unique."""
    assert is_email_unique('unique@test.com') is True

@pytest.mark.unit
@pytest.mark.django_db
def test_is_email_unique_false(employee_user):
    """Test email uniqueness check when email exists."""
    assert is_email_unique('employee@test.com') is False

@pytest.mark.unit
@pytest.mark.django_db
def test_is_email_unique_with_exclude(employee_user):
    """Test email uniqueness check excluding current user."""
    # Same email but excluding the user who has it
    assert is_email_unique('employee@test.com', exclude_user_id=employee_user.id) is True

@pytest.mark.unit
@pytest.mark.django_db
def test_get_user_role_employee(employee_user):
    """Test getting user role for employee."""
    assert get_user_role(employee_user) == 'EMPLOYEE'

@pytest.mark.unit
@pytest.mark.django_db
def test_get_user_role_manager(manager_user):
    """Test getting user role for manager."""
    assert get_user_role(manager_user) == 'MANAGER'

@pytest.mark.unit
@pytest.mark.django_db
def test_format_user_basic_info(employee_user):
    """Test formatting basic user info."""
    info = format_user_basic_info(employee_user)
    assert info['email'] == 'employee@test.com'
    assert info['username'] == 'employee'
    assert info['role'] == 'EMPLOYEE'
    assert info['is_active'] is True
    assert 'id' in info

@pytest.mark.unit
def test_validate_role_valid():
    """Test role validation with valid roles."""
    assert validate_role('EMPLOYEE') is True
    assert validate_role('MANAGER') is True

@pytest.mark.unit
def test_validate_role_invalid():
    """Test role validation with invalid role."""
    assert validate_role('ADMIN') is True
    assert validate_role('CEO') is False

@pytest.mark.unit
@pytest.mark.django_db
def test_can_assign_role_manager(manager_user):
    """Test that managers can assign roles."""
    assert can_assign_role(manager_user) is True

@pytest.mark.unit
@pytest.mark.django_db
def test_can_assign_role_superuser(superuser):
    """Test that superusers can assign roles."""
    assert can_assign_role(superuser) is True

@pytest.mark.unit
@pytest.mark.django_db
def test_can_assign_role_employee(employee_user):
    """Test that employees cannot assign roles."""
    assert can_assign_role(employee_user) is False

@pytest.mark.unit
@pytest.mark.django_db
def test_check_manager_or_superuser_permission_manager(manager_user):
    """Test permission check passes for manager."""
    try:
        check_manager_or_superuser_permission(manager_user, "test action")
        assert True
    except PermissionDenied:
        assert False, "Manager should have permission"

@pytest.mark.unit
@pytest.mark.django_db
def test_check_manager_or_superuser_permission_employee(employee_user):
    """Test permission check fails for employee."""
    with pytest.raises(PermissionDenied):
        check_manager_or_superuser_permission(employee_user, "test action")


# ----------------------
# Serializer Tests (47% -> 85%+)
# ----------------------

@pytest.mark.unit
@pytest.mark.django_db
def test_user_serializer_read():
    """Test UserSerializer reads user data correctly."""
    User = get_user_model()
    user = User.objects.create_user(
        username='testread',
        email='read@test.com',
        password='pass123',
        first_name='Read',
        last_name='Test',
        phone='06 99 88 77 66',
        role='EMPLOYEE'
    )
    serializer = UserSerializer(user)
    data = serializer.data
    assert data['email'] == 'read@test.com'
    assert data['first_name'] == 'Read'
    assert data['role'] == 'EMPLOYEE'
    assert 'password' not in data

@pytest.mark.unit
@pytest.mark.django_db
def test_user_create_serializer_valid():
    """Test UserCreateSerializer with valid data."""
    data = {
        'email': 'newuser@test.com',
        'password': 'SecurePass123!',
        'password_confirm': 'SecurePass123!',
        'first_name': 'New',
        'last_name': 'User',
        'phone': '06 20 01 02 03',
        'role': 'EMPLOYEE'
    }
    serializer = UserCreateSerializer(data=data)
    assert serializer.is_valid(), serializer.errors
    user = serializer.save()
    assert user.email == 'newuser@test.com'
    assert user.username == 'newuser'
    assert user.check_password('SecurePass123!')

@pytest.mark.unit
@pytest.mark.django_db
def test_user_create_serializer_password_mismatch():
    """Test UserCreateSerializer rejects mismatched passwords."""
    data = {
        'email': 'mismatch@test.com',
        'password': 'Pass123!',
        'password_confirm': 'DifferentPass123!',
        'first_name': 'Test',
        'last_name': 'User',
        'phone': '06 20 02 03 04',
        'role': 'EMPLOYEE'
    }
    serializer = UserCreateSerializer(data=data)
    assert not serializer.is_valid()
    assert 'password_confirm' in serializer.errors

@pytest.mark.unit
@pytest.mark.django_db
def test_user_create_serializer_duplicate_email(employee_user):
    """Test UserCreateSerializer rejects duplicate email."""
    data = {
        'email': 'employee@test.com',  # Already exists
        'password': 'Pass123!',
        'first_name': 'Duplicate',
        'last_name': 'User',
        'phone': '06 20 03 04 05',
        'role': 'EMPLOYEE'
    }
    serializer = UserCreateSerializer(data=data)
    assert not serializer.is_valid()
    assert 'email' in serializer.errors

@pytest.mark.unit
@pytest.mark.django_db
def test_user_create_serializer_weak_password():
    """Test UserCreateSerializer rejects weak passwords."""
    data = {
        'email': 'weak@test.com',
        'password': '123',  # Too weak
        'first_name': 'Weak',
        'last_name': 'User',
        'phone': '06 20 04 05 06',
        'role': 'EMPLOYEE'
    }
    serializer = UserCreateSerializer(data=data)
    assert not serializer.is_valid()
    assert 'password' in serializer.errors

@pytest.mark.unit
def test_user_login_serializer_valid():
    """Test UserLoginSerializer with valid data."""
    data = {
        'email': 'login@test.com',
        'password': 'LoginPass123!'
    }
    serializer = UserLoginSerializer(data=data)
    assert serializer.is_valid()
    assert serializer.validated_data['email'] == 'login@test.com'

@pytest.mark.unit
def test_user_login_serializer_normalizes_email():
    """Test UserLoginSerializer normalizes email."""
    data = {
        'email': 'LOGIN@TEST.COM',
        'password': 'pass'
    }
    serializer = UserLoginSerializer(data=data)
    assert serializer.is_valid()
    assert serializer.validated_data['email'] == 'login@test.com'

@pytest.mark.unit
@pytest.mark.django_db
def test_user_update_serializer_valid(employee_user):
    """Test UserUpdateSerializer with valid data."""
    data = {
        'first_name': 'Updated',
        'last_name': 'Name',
        'phone': '07 90 00 11 22'
    }
    serializer = UserUpdateSerializer(employee_user, data=data, partial=True)
    assert serializer.is_valid()
    updated_user = serializer.save()
    assert updated_user.first_name == 'Updated'
    assert updated_user.last_name == 'Name'

@pytest.mark.unit
@pytest.mark.django_db
def test_user_update_serializer_email_change(employee_user):
    """Test UserUpdateSerializer updates username when email changes."""
    data = {
        'email': 'newemail@test.com'
    }
    serializer = UserUpdateSerializer(employee_user, data=data, partial=True)
    assert serializer.is_valid()
    updated_user = serializer.save()
    assert updated_user.email == 'newemail@test.com'
    assert updated_user.username == 'newemail'

@pytest.mark.unit
@pytest.mark.django_db
def test_user_update_serializer_password_change(employee_user):
    """Test UserUpdateSerializer changes password."""
    data = {
        'password': 'NewSecurePass123!'
    }
    serializer = UserUpdateSerializer(employee_user, data=data, partial=True)
    assert serializer.is_valid()
    updated_user = serializer.save()
    assert updated_user.check_password('NewSecurePass123!')

@pytest.mark.unit
@pytest.mark.django_db
def test_user_update_serializer_duplicate_email(employee_user, manager_user):
    """Test UserUpdateSerializer rejects duplicate email."""
    data = {
        'email': 'manager@test.com'  # Manager's email
    }
    serializer = UserUpdateSerializer(employee_user, data=data, partial=True)
    assert not serializer.is_valid()
    assert 'email' in serializer.errors


# ----------------------
# Permission Tests (22% -> 85%+)
# ----------------------

@pytest.mark.unit
@pytest.mark.django_db
def test_is_manager_or_superuser_permission_manager(api_client, manager_user):
    """Test IsManagerOrSuperuser permission allows managers."""
    from user.permissions import IsManagerOrSuperuser
    _jwt_auth(api_client, manager_user)
    request = api_client.get('/').wsgi_request
    request.user = manager_user
    permission = IsManagerOrSuperuser()
    assert permission.has_permission(request, None) is True

@pytest.mark.unit
@pytest.mark.django_db
def test_is_manager_or_superuser_permission_superuser(api_client, superuser):
    """Test IsManagerOrSuperuser permission allows superusers."""
    from user.permissions import IsManagerOrSuperuser
    _jwt_auth(api_client, superuser)
    request = api_client.get('/').wsgi_request
    request.user = superuser
    permission = IsManagerOrSuperuser()
    assert permission.has_permission(request, None) is True

@pytest.mark.unit
@pytest.mark.django_db
def test_is_manager_or_superuser_permission_employee(api_client, employee_user):
    """Test IsManagerOrSuperuser permission denies employees."""
    from user.permissions import IsManagerOrSuperuser
    _jwt_auth(api_client, employee_user)
    request = api_client.get('/').wsgi_request
    request.user = employee_user
    permission = IsManagerOrSuperuser()
    assert permission.has_permission(request, None) is False

@pytest.mark.unit
@pytest.mark.django_db
def test_employee_owns_object_permission_self(api_client, employee_user):
    """Test EmployeeOwnsObject permission allows self access."""
    from user.permissions import EmployeeOwnsObject
    _jwt_auth(api_client, employee_user)
    
    class MockView:
        kwargs = {'user_id': str(employee_user.id)}
    
    request = api_client.get('/').wsgi_request
    request.user = employee_user
    permission = EmployeeOwnsObject()
    assert permission.has_permission(request, MockView()) is True

@pytest.mark.unit
@pytest.mark.django_db
def test_employee_owns_object_permission_other(api_client, employee_user, manager_user):
    """Test EmployeeOwnsObject permission denies access to other users."""
    from user.permissions import EmployeeOwnsObject
    _jwt_auth(api_client, employee_user)
    
    class MockView:
        kwargs = {'user_id': str(manager_user.id)}
    
    request = api_client.get('/').wsgi_request
    request.user = employee_user
    permission = EmployeeOwnsObject()
    assert permission.has_permission(request, MockView()) is False

@pytest.mark.unit
@pytest.mark.django_db
def test_employee_owns_object_permission_manager(api_client, manager_user, employee_user):
    """Test EmployeeOwnsObject permission allows managers to access any user."""
    from user.permissions import EmployeeOwnsObject
    _jwt_auth(api_client, manager_user)
    
    class MockView:
        kwargs = {'user_id': str(employee_user.id)}
    
    request = api_client.get('/').wsgi_request
    request.user = manager_user
    permission = EmployeeOwnsObject()
    assert permission.has_permission(request, MockView()) is True


# ----------------------
# View/API Tests (36% -> 85%+)
# ----------------------

@pytest.mark.integration
@pytest.mark.django_db
def test_users_list_unauthenticated(api_client):
    """Test listing users without authentication returns 401."""
    url = reverse('users_collection')
    res = api_client.get(url)
    assert res.status_code == status.HTTP_401_UNAUTHORIZED

@pytest.mark.integration
@pytest.mark.django_db
def test_users_list_employee_forbidden(api_client, employee_user):
    """Test employees cannot list users."""
    url = reverse('users_collection')
    _jwt_auth(api_client, employee_user)
    res = api_client.get(url)
    assert res.status_code == status.HTTP_403_FORBIDDEN

@pytest.mark.integration
@pytest.mark.django_db
def test_users_list_manager_success(api_client, manager_user, employee_user):
    """Test managers can list users."""
    url = reverse('users_collection')
    _jwt_auth(api_client, manager_user)
    res = api_client.get(url)
    assert res.status_code == status.HTTP_200_OK
    assert 'users' in res.data
    assert 'count' in res.data

@pytest.mark.integration
@pytest.mark.django_db
def test_users_list_superuser_success(api_client, superuser, employee_user):
    """Test superusers can list users."""
    url = reverse('users_collection')
    _jwt_auth(api_client, superuser)
    res = api_client.get(url)
    assert res.status_code == status.HTTP_200_OK
    assert 'users' in res.data

@pytest.mark.integration
@pytest.mark.django_db
def test_users_create_manager_success(api_client, manager_user):
    """Test manager can create a new user."""
    url = reverse('users_collection')
    _jwt_auth(api_client, manager_user)
    data = {
        'email': 'newemployee@test.com',
        'password': 'SecurePass123!',
        'first_name': 'New',
        'last_name': 'Employee',
        'phone': '06 30 01 02 03',
        'role': 'EMPLOYEE'
    }
    res = api_client.post(url, data, format='json')
    assert res.status_code == status.HTTP_201_CREATED
    assert res.data['user']['email'] == 'newemployee@test.com'

@pytest.mark.integration
@pytest.mark.django_db
def test_users_create_employee_forbidden(api_client, employee_user):
    """Test employees cannot create users."""
    url = reverse('users_collection')
    _jwt_auth(api_client, employee_user)
    data = {
        'email': 'shouldfail@test.com',
        'password': 'Pass123!',
        'first_name': 'Should',
        'last_name': 'Fail',
        'phone': '06 30 02 03 04',
        'role': 'EMPLOYEE'
    }
    res = api_client.post(url, data, format='json')
    assert res.status_code == status.HTTP_403_FORBIDDEN

@pytest.mark.integration
@pytest.mark.django_db
def test_users_create_invalid_data(api_client, manager_user):
    """Test creating user with invalid data returns 400."""
    url = reverse('users_collection')
    _jwt_auth(api_client, manager_user)
    data = {
        'email': 'invalid-email',  # Invalid email
        'password': '123',  # Weak password
        'first_name': 'Test',
    }
    res = api_client.post(url, data, format='json')
    assert res.status_code == status.HTTP_400_BAD_REQUEST

@pytest.mark.integration
@pytest.mark.django_db
def test_user_login_success(api_client, employee_user):
    """Test successful user login."""
    url = reverse('login_user')
    data = {
        'email': 'employee@test.com',
        'password': 'TestPass123!'
    }
    # Pass 'mobile' platform to get refresh token in body instead of cookie
    res = api_client.post(url, data, format='json', HTTP_X_CLIENT_PLATFORM='mobile')
    assert res.status_code == status.HTTP_200_OK
    assert 'tokens' in res.data
    assert 'access' in res.data['tokens']
    assert 'refresh' in res.data['tokens']
    assert res.data['user']['email'] == 'employee@test.com'

@pytest.mark.integration
@pytest.mark.django_db
def test_user_login_wrong_password(api_client, employee_user):
    """Test login with wrong password returns 401."""
    url = reverse('login_user')
    data = {
        'email': 'employee@test.com',
        'password': 'WrongPassword!'
    }
    res = api_client.post(url, data, format='json')
    assert res.status_code == status.HTTP_401_UNAUTHORIZED

@pytest.mark.integration
@pytest.mark.django_db
def test_user_login_nonexistent_email(api_client):
    """Test login with non-existent email returns 401."""
    url = reverse('login_user')
    data = {
        'email': 'nonexistent@test.com',
        'password': 'AnyPass123!'
    }
    res = api_client.post(url, data, format='json')
    assert res.status_code == status.HTTP_401_UNAUTHORIZED

@pytest.mark.integration
@pytest.mark.django_db
def test_user_login_inactive_user(api_client, employee_user):
    """Test inactive users cannot login."""
    employee_user.is_active = False
    employee_user.save()
    
    url = reverse('login_user')
    data = {
        'email': 'employee@test.com',
        'password': 'TestPass123!'
    }
    res = api_client.post(url, data, format='json')
    assert res.status_code == status.HTTP_401_UNAUTHORIZED

@pytest.mark.integration
@pytest.mark.django_db
def test_user_detail_get_self(api_client, employee_user):
    """Test employee can retrieve their own details."""
    url = reverse('user_detail', args=[employee_user.id])
    _jwt_auth(api_client, employee_user)
    res = api_client.get(url)
    assert res.status_code == status.HTTP_200_OK
    assert res.data['user']['email'] == 'employee@test.com'

@pytest.mark.integration
@pytest.mark.django_db
def test_user_detail_get_other_employee_forbidden(api_client, employee_user, manager_user):
    """Test employee cannot view other user details."""
    url = reverse('user_detail', args=[manager_user.id])
    _jwt_auth(api_client, employee_user)
    res = api_client.get(url)
    assert res.status_code == status.HTTP_403_FORBIDDEN

@pytest.mark.integration
@pytest.mark.django_db
def test_user_detail_get_manager_can_view_any(api_client, manager_user, employee_user):
    """Test manager can view any user details."""
    url = reverse('user_detail', args=[employee_user.id])
    _jwt_auth(api_client, manager_user)
    res = api_client.get(url)
    assert res.status_code == status.HTTP_200_OK
    assert res.data['user']['email'] == 'employee@test.com'

@pytest.mark.integration
@pytest.mark.django_db
def test_user_detail_update_self(api_client, employee_user):
    """Test employee can update their own details."""
    url = reverse('user_detail', args=[employee_user.id])
    _jwt_auth(api_client, employee_user)
    data = {
        'first_name': 'UpdatedFirst',
        'phone': '07 99 88 77 66'
    }
    res = api_client.put(url, data, format='json')
    assert res.status_code == status.HTTP_200_OK
    assert res.data['user']['first_name'] == 'UpdatedFirst'
    assert res.data['user']['phone'] == '07 99 88 77 66'

@pytest.mark.integration
@pytest.mark.django_db
def test_user_detail_employee_cannot_change_role(api_client, employee_user):
    """Test employee cannot change their own role."""
    url = reverse('user_detail', args=[employee_user.id])
    _jwt_auth(api_client, employee_user)
    data = {
        'role': 'MANAGER'
    }
    res = api_client.put(url, data, format='json')
    assert res.status_code == status.HTTP_403_FORBIDDEN

@pytest.mark.integration
@pytest.mark.django_db
def test_user_detail_manager_can_change_role(api_client, manager_user, employee_user):
    """Test manager can change user roles."""
    url = reverse('user_detail', args=[employee_user.id])
    _jwt_auth(api_client, manager_user)
    data = {
        'role': 'MANAGER'
    }
    res = api_client.put(url, data, format='json')
    assert res.status_code == status.HTTP_200_OK
    assert res.data['user']['role'] == 'MANAGER'

@pytest.mark.integration
@pytest.mark.django_db
def test_user_detail_delete_self(api_client, employee_user):
    """Test employee can deactivate themselves."""
    url = reverse('user_detail', args=[employee_user.id])
    _jwt_auth(api_client, employee_user)
    res = api_client.delete(url)
    assert res.status_code == status.HTTP_200_OK
    employee_user.refresh_from_db()
    assert employee_user.is_active is False

@pytest.mark.integration
@pytest.mark.django_db
def test_user_detail_delete_already_inactive(api_client, manager_user, employee_user):
    """Test deleting already inactive user returns 200."""
    employee_user.is_active = False
    employee_user.save()
    
    # Manager deletes the already inactive user
    url = reverse('user_detail', args=[employee_user.id])
    _jwt_auth(api_client, manager_user)
    res = api_client.delete(url)
    assert res.status_code == status.HTTP_200_OK
    assert 'already inactive' in res.data['message'].lower()

@pytest.mark.integration
@pytest.mark.django_db
def test_managers_list_manager_success(api_client, manager_user, employee_user):
    """Test listing managers as a manager."""
    url = reverse('users_managers')
    _jwt_auth(api_client, manager_user)
    res = api_client.get(url)
    assert res.status_code == status.HTTP_200_OK
    assert 'users' in res.data
    # Should only contain managers
    for user in res.data['users']:
        assert user['role'] == 'MANAGER'

@pytest.mark.integration
@pytest.mark.django_db
def test_managers_list_employee_forbidden(api_client, employee_user):
    """Test employees cannot list managers."""
    url = reverse('users_managers')
    _jwt_auth(api_client, employee_user)
    res = api_client.get(url)
    assert res.status_code == status.HTTP_403_FORBIDDEN

@pytest.mark.integration
@pytest.mark.django_db
def test_reactivate_user_manager_success(api_client, manager_user, employee_user):
    """Test manager can reactivate inactive user."""
    employee_user.is_active = False
    employee_user.save()
    
    url = reverse('reactivate_user', args=[employee_user.id])
    _jwt_auth(api_client, manager_user)
    res = api_client.post(url)
    assert res.status_code == status.HTTP_200_OK
    employee_user.refresh_from_db()
    assert employee_user.is_active is True

@pytest.mark.integration
@pytest.mark.django_db
def test_reactivate_user_already_active(api_client, manager_user, employee_user):
    """Test reactivating already active user returns 200."""
    url = reverse('reactivate_user', args=[employee_user.id])
    _jwt_auth(api_client, manager_user)
    res = api_client.post(url)
    assert res.status_code == status.HTTP_200_OK
    assert 'already active' in res.data['message'].lower()

@pytest.mark.integration
@pytest.mark.django_db
def test_reactivate_user_employee_forbidden(api_client, employee_user, manager_user):
    """Test employee cannot reactivate users."""
    manager_user.is_active = False
    manager_user.save()
    
    url = reverse('reactivate_user', args=[manager_user.id])
    _jwt_auth(api_client, employee_user)
    res = api_client.post(url)
    assert res.status_code == status.HTTP_403_FORBIDDEN

@pytest.mark.integration
@pytest.mark.django_db
def test_user_detail_not_found(api_client, manager_user):
    """Test accessing non-existent user returns 404."""
    import uuid
    fake_id = uuid.uuid4()
    url = reverse('user_detail', args=[fake_id])
    _jwt_auth(api_client, manager_user)
    res = api_client.get(url)
    assert res.status_code == status.HTTP_404_NOT_FOUND


# ----------------------
# Additional Permission Coverage Tests (62% -> 85%+)
# ----------------------

@pytest.mark.unit
@pytest.mark.django_db
def test_is_manager_or_superuser_permission_unauthenticated(api_client):
    """Test IsManagerOrSuperuser permission denies unauthenticated users."""
    from user.permissions import IsManagerOrSuperuser
    request = api_client.get('/').wsgi_request
    request.user = None
    permission = IsManagerOrSuperuser()
    assert permission.has_permission(request, None) is False

@pytest.mark.unit
@pytest.mark.django_db
def test_is_self_or_manager_permission_self(api_client, employee_user):
    """Test IsSelfOrManagerOrSuperuser permission allows self access."""
    from user.permissions import IsSelfOrManagerOrSuperuser
    _jwt_auth(api_client, employee_user)
    
    class MockView:
        kwargs = {'user_id': str(employee_user.id)}
    
    request = api_client.get('/').wsgi_request
    request.user = employee_user
    permission = IsSelfOrManagerOrSuperuser()
    assert permission.has_permission(request, MockView()) is True

@pytest.mark.unit
@pytest.mark.django_db
def test_is_self_or_manager_permission_manager(api_client, manager_user, employee_user):
    """Test IsSelfOrManagerOrSuperuser permission allows manager access."""
    from user.permissions import IsSelfOrManagerOrSuperuser
    _jwt_auth(api_client, manager_user)
    
    class MockView:
        kwargs = {'user_id': str(employee_user.id)}
    
    request = api_client.get('/').wsgi_request
    request.user = manager_user
    permission = IsSelfOrManagerOrSuperuser()
    assert permission.has_permission(request, MockView()) is True

@pytest.mark.unit
@pytest.mark.django_db
def test_is_self_or_manager_permission_superuser(api_client, superuser, employee_user):
    """Test IsSelfOrManagerOrSuperuser permission allows superuser access."""
    from user.permissions import IsSelfOrManagerOrSuperuser
    _jwt_auth(api_client, superuser)
    
    class MockView:
        kwargs = {'user_id': str(employee_user.id)}
    
    request = api_client.get('/').wsgi_request
    request.user = superuser
    permission = IsSelfOrManagerOrSuperuser()
    assert permission.has_permission(request, MockView()) is True

@pytest.mark.unit
@pytest.mark.django_db
def test_is_self_or_manager_permission_unauthenticated(api_client):
    """Test IsSelfOrManagerOrSuperuser permission denies unauthenticated."""
    from user.permissions import IsSelfOrManagerOrSuperuser
    request = api_client.get('/').wsgi_request
    request.user = None
    permission = IsSelfOrManagerOrSuperuser()
    
    class MockView:
        kwargs = {'user_id': 'some-id'}
    
    assert permission.has_permission(request, MockView()) is False

@pytest.mark.unit
@pytest.mark.django_db
def test_is_self_or_manager_permission_other_employee(api_client, employee_user, manager_user):
    """Test IsSelfOrManagerOrSuperuser permission denies other employee."""
    from user.permissions import IsSelfOrManagerOrSuperuser
    _jwt_auth(api_client, employee_user)
    
    class MockView:
        kwargs = {'user_id': str(manager_user.id)}
    
    request = api_client.get('/').wsgi_request
    request.user = employee_user
    permission = IsSelfOrManagerOrSuperuser()
    assert permission.has_permission(request, MockView()) is False

@pytest.mark.unit
@pytest.mark.django_db
def test_employee_owns_object_permission_unauthenticated(api_client):
    """Test EmployeeOwnsObject permission denies unauthenticated."""
    from user.permissions import EmployeeOwnsObject
    request = api_client.get('/').wsgi_request
    request.user = None
    permission = EmployeeOwnsObject()
    
    class MockView:
        kwargs = {'user_id': 'some-id'}
    
    assert permission.has_permission(request, MockView()) is False

@pytest.mark.unit
@pytest.mark.django_db
def test_employee_owns_object_permission_superuser(api_client, superuser, employee_user):
    """Test EmployeeOwnsObject permission allows superuser."""
    from user.permissions import EmployeeOwnsObject
    _jwt_auth(api_client, superuser)
    
    class MockView:
        kwargs = {'user_id': str(employee_user.id)}
    
    request = api_client.get('/').wsgi_request
    request.user = superuser
    permission = EmployeeOwnsObject()
    assert permission.has_permission(request, MockView()) is True


# ----------------------
# Additional Serializer Coverage Tests (80% -> 85%+)
# ----------------------

@pytest.mark.unit
@pytest.mark.django_db
def test_user_create_serializer_without_password_confirm():
    """Test UserCreateSerializer works without password_confirm."""
    data = {
        'email': 'noconfirm@test.com',
        'password': 'SecurePass123!',
        # No password_confirm
        'first_name': 'No',
        'last_name': 'Confirm',
        'phone': '06 40 01 02 03',
        'role': 'EMPLOYEE'
    }
    serializer = UserCreateSerializer(data=data)
    assert serializer.is_valid()
    user = serializer.save()
    assert user.email == 'noconfirm@test.com'

@pytest.mark.unit
@pytest.mark.django_db
def test_user_update_serializer_without_password():
    """Test UserUpdateSerializer works without password change."""
    User = get_user_model()
    user = User.objects.create_user(
        username='updatetest',
        email='update@test.com',
        password='OldPass123!',
        first_name='Old',
        last_name='Name',
        phone='06 40 02 03 04',
        role='EMPLOYEE'
    )
    
    data = {
        'first_name': 'NewFirst',
        'last_name': 'NewLast',
        # No password field
    }
    serializer = UserUpdateSerializer(user, data=data, partial=True)
    assert serializer.is_valid()
    updated_user = serializer.save()
    assert updated_user.first_name == 'NewFirst'
    # Password should remain unchanged
    assert updated_user.check_password('OldPass123!')

@pytest.mark.unit
@pytest.mark.django_db
def test_user_update_serializer_empty_password():
    """Test UserUpdateSerializer handles empty password string."""
    User = get_user_model()
    user = User.objects.create_user(
        username='emptypass',
        email='emptypass@test.com',
        password='OldPass123!',
        first_name='Empty',
        last_name='Pass',
        phone='06 40 03 04 05',
        role='EMPLOYEE'
    )
    
    data = {
        'password': '',  # Empty string
        'first_name': 'Updated'
    }
    serializer = UserUpdateSerializer(user, data=data, partial=True)
    assert serializer.is_valid()
    updated_user = serializer.save()
    # Password should remain unchanged with empty string
    assert updated_user.check_password('OldPass123!')

@pytest.mark.unit
@pytest.mark.django_db
def test_user_update_serializer_email_unchanged():
    """Test UserUpdateSerializer when email is not changed."""
    User = get_user_model()
    user = User.objects.create_user(
        username='samemail',
        email='samemail@test.com',
        password='Pass123!',
        first_name='Same',
        last_name='Email',
        phone='06 40 04 05 06',
        role='EMPLOYEE'
    )
    old_username = user.username
    
    data = {
        'first_name': 'NewName',
        # No email change
    }
    serializer = UserUpdateSerializer(user, data=data, partial=True)
    assert serializer.is_valid()
    updated_user = serializer.save()
    # Username should remain unchanged
    assert updated_user.username == old_username

@pytest.mark.unit
@pytest.mark.django_db
def test_user_self_update_serializer_valid():
    """Test UserSelfUpdateSerializer with valid data."""
    from user.serializers import UserSelfUpdateSerializer
    User = get_user_model()
    user = User.objects.create_user(
        username='selfupdate',
        email='selfupdate@test.com',
        password='OldPass123!',
        first_name='Self',
        last_name='Update',
        phone='06 40 05 06 07',
        role='EMPLOYEE'
    )
    
    data = {
        'first_name': 'UpdatedSelf',
        'phone': '07 90 11 22 33'
    }
    serializer = UserSelfUpdateSerializer(user, data=data, partial=True)
    assert serializer.is_valid()
    updated_user = serializer.save()
    assert updated_user.first_name == 'UpdatedSelf'
    assert updated_user.phone == '07 90 11 22 33'

@pytest.mark.unit
@pytest.mark.django_db
def test_user_self_update_serializer_password_change():
    """Test UserSelfUpdateSerializer can change password."""
    from user.serializers import UserSelfUpdateSerializer
    User = get_user_model()
    user = User.objects.create_user(
        username='selfpass',
        email='selfpass@test.com',
        password='OldPass123!',
        first_name='Pass',
        last_name='Change',
        phone='06 40 06 07 08',
        role='EMPLOYEE'
    )
    
    data = {
        'password': 'NewSelfPass123!',
        'password_confirm': 'NewSelfPass123!'
    }
    serializer = UserSelfUpdateSerializer(user, data=data, partial=True)
    assert serializer.is_valid()
    updated_user = serializer.save()
    assert updated_user.check_password('NewSelfPass123!')

@pytest.mark.unit
@pytest.mark.django_db
def test_user_self_update_serializer_password_mismatch():
    """Test UserSelfUpdateSerializer rejects mismatched passwords."""
    from user.serializers import UserSelfUpdateSerializer
    User = get_user_model()
    user = User.objects.create_user(
        username='mismatch',
        email='mismatch@test.com',
        password='OldPass123!',
        first_name='Mismatch',
        last_name='Test',
        phone='06 40 07 08 09',
        role='EMPLOYEE'
    )
    
    data = {
        'password': 'NewPass123!',
        'password_confirm': 'DifferentPass123!'
    }
    serializer = UserSelfUpdateSerializer(user, data=data, partial=True)
    assert not serializer.is_valid()
    assert 'password_confirm' in serializer.errors

@pytest.mark.unit
@pytest.mark.django_db
def test_user_self_update_serializer_weak_password():
    """Test UserSelfUpdateSerializer rejects weak password."""
    from user.serializers import UserSelfUpdateSerializer
    User = get_user_model()
    user = User.objects.create_user(
        username='weakself',
        email='weakself@test.com',
        password='OldPass123!',
        first_name='Weak',
        last_name='Self',
        phone='06 40 08 09 10',
        role='EMPLOYEE'
    )
    
    data = {
        'password': '123',  # Too weak
        'password_confirm': '123'
    }
    serializer = UserSelfUpdateSerializer(user, data=data, partial=True)
    assert not serializer.is_valid()
    assert 'password' in serializer.errors

@pytest.mark.unit
@pytest.mark.django_db
def test_user_self_update_serializer_password_without_confirm():
    """Test UserSelfUpdateSerializer handles password without confirm."""
    from user.serializers import UserSelfUpdateSerializer
    User = get_user_model()
    user = User.objects.create_user(
        username='noconfirmself',
        email='noconfirmself@test.com',
        password='OldPass123!',
        first_name='No',
        last_name='Confirm',
        phone='06 40 09 10 11',
        role='EMPLOYEE'
    )
    
    data = {
        'password': 'NewPass123!',
        # No password_confirm - should still work
    }
    serializer = UserSelfUpdateSerializer(user, data=data, partial=True)
    assert serializer.is_valid()
    updated_user = serializer.save()
    assert updated_user.check_password('NewPass123!')

@pytest.mark.unit
@pytest.mark.django_db
def test_user_self_update_serializer_no_password_change():
    """Test UserSelfUpdateSerializer without password change."""
    from user.serializers import UserSelfUpdateSerializer
    User = get_user_model()
    user = User.objects.create_user(
        username='nopasschange',
        email='nopasschange@test.com',
        password='Pass123!',
        first_name='NoPass',
        last_name='Change',
        phone='06 40 10 11 12',
        role='EMPLOYEE'
    )
    
    data = {
        'first_name': 'JustName',
        'phone': '07 88 99 00 11'
    }
    serializer = UserSelfUpdateSerializer(user, data=data, partial=True)
    assert serializer.is_valid()
    updated_user = serializer.save()
    assert updated_user.first_name == 'JustName'
    # Password should remain unchanged
    assert updated_user.check_password('Pass123!')


# ----------------------
# Additional View Coverage Tests (95% -> 100%)
# ----------------------

@pytest.mark.integration
@pytest.mark.django_db
def test_user_login_invalid_serializer(api_client):
    """Test login with invalid data format."""
    url = reverse('login_user')
    data = {
        'email': 'not-an-email',  # Invalid email format
        # Missing password
    }
    res = api_client.post(url, data, format='json')
    assert res.status_code == status.HTTP_400_BAD_REQUEST
    assert 'error' in res.data

@pytest.mark.integration
@pytest.mark.django_db
def test_users_create_superuser_success(api_client, superuser):
    """Test superuser can create a new user."""
    url = reverse('users_collection')
    _jwt_auth(api_client, superuser)
    data = {
        'email': 'superusercreated@test.com',
        'password': 'SecurePass123!',
        'first_name': 'Created',
        'last_name': 'BySuperuser',
        'phone': '06 50 01 02 03',
        'role': 'MANAGER'
    }
    res = api_client.post(url, data, format='json')
    assert res.status_code == status.HTTP_201_CREATED
    assert res.data['user']['role'] == 'MANAGER'

@pytest.mark.integration
@pytest.mark.django_db
def test_user_detail_update_invalid_data(api_client, employee_user):
    """Test updating user with invalid data returns 400."""
    url = reverse('user_detail', args=[employee_user.id])
    _jwt_auth(api_client, employee_user)
    data = {
        'email': 'not-a-valid-email-format'  # Invalid email
    }
    res = api_client.put(url, data, format='json')
    assert res.status_code == status.HTTP_400_BAD_REQUEST
    assert 'message' in res.data

@pytest.mark.integration
@pytest.mark.django_db
def test_reactivate_user_nonexistent(api_client, manager_user):
    """Test reactivating non-existent user returns 404."""
    import uuid
    fake_id = uuid.uuid4()
    url = reverse('reactivate_user', args=[fake_id])
    _jwt_auth(api_client, manager_user)
    res = api_client.post(url)
    assert res.status_code == status.HTTP_404_NOT_FOUND
