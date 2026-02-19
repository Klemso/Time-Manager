import datetime as dt
import pytest

from django.core.exceptions import ValidationError
from django.contrib.auth import get_user_model
from django.db import IntegrityError
from django.urls import reverse
from django.utils import timezone

from rest_framework.test import APIClient
from rest_framework import status
from rest_framework_simplejwt.tokens import RefreshToken

from team_manager.models import Team, TeamMembership

# ---------------------------
# Fixtures / simple factories
# ---------------------------

@pytest.fixture
def User():
    return get_user_model()

@pytest.fixture
def now():
    """Fixed reference time for deterministic tests"""
    return timezone.make_aware(dt.datetime(2025, 1, 10, 9, 0, 0))

@pytest.fixture
def monkey_now(monkeypatch, now):
    """
    Patch django.utils.timezone.now() globally for auto_now_add fields
    """
    monkeypatch.setattr(timezone, "now", lambda: now)
    class _helper:
        def set(self, new_dt):
            monkeypatch.setattr(timezone, "now", lambda: new_dt)
    return _helper()

def create_test_user(User, role, username_prefix):
    """Helper function to create test users with consistent data"""
    return User.objects.create_user(
        username=username_prefix,
        email=f"{username_prefix}@example.com",
        password="pass1234!",
        first_name=username_prefix.title(),
        last_name=role.title(),
        role=role,
        phone=str(hash(username_prefix))[:3]  # Use hash for unique but consistent phone numbers
    )

@pytest.fixture
def manager(User):
    """Create a test manager user"""
    return create_test_user(User, "MANAGER", "manager")

@pytest.fixture
def employee(User):
    """Create a test employee user"""
    return create_test_user(User, "EMPLOYEE", "employee")

@pytest.fixture
def other_employee(User):
    """Create another test employee user"""
    return create_test_user(User, "EMPLOYEE", "other_employee")

@pytest.fixture
def team(manager):
    return Team.objects.create(
        name="Core Team",
        description="Main team",
        manager=manager
    )

@pytest.fixture
def membership(team, employee):
    return TeamMembership.objects.create(
        team=team,
        user=employee
    )

@pytest.fixture
def api():
    return APIClient()

# ----------------
# JWT auth helper
# ----------------

def _jwt_auth(api: APIClient, user):
    token = RefreshToken.for_user(user).access_token
    api.credentials(HTTP_AUTHORIZATION=f"Bearer {str(token)}")
    return api

# ----------------
# Model unit tests 
# ----------------

@pytest.mark.unit
@pytest.mark.django_db
def test_create_team(manager, monkey_now):
    """
    Test basic team creation functionality.
    Verifies that:
    1. Team can be created with valid data
    2. All fields are saved correctly
    3. Auto timestamps are set
    """
    test_date = timezone.now()
    
    team = Team.objects.create(
        name='Test Team',
        description='A test team',
        manager=manager
    )
    assert team.name == 'Test Team', "Team name should be saved exactly as provided"
    assert team.description == 'A test team', "Team description should be saved exactly as provided"
    assert team.manager == manager, "Manager should be set to provided user"
    assert team.created_at.date() == test_date.date(), "created_at should be set to current time"
    assert team.updated_at.date() == test_date.date(), "updated_at should be set to current time"

@pytest.mark.unit
@pytest.mark.django_db
def test_team_str_method(team):
    """
    Test Team model's string representation.
    Should format as: 'Team Name (Manager: First Last)'
    """
    expected = f'Core Team (Manager: {team.manager.first_name} {team.manager.last_name})'
    assert str(team) == expected, \
        "Team string representation should include name and manager's full name"

@pytest.mark.unit
@pytest.mark.django_db
def test_team_membership_creation(team, employee, monkey_now):
    """
    Test creation and relationships of TeamMembership.
    Verifies:
    1. Basic membership creation
    2. Relationship from both team and user sides
    3. Auto timestamp setting
    """
    test_date = timezone.now()
    
    membership = TeamMembership.objects.create(
        team=team,
        user=employee
    )
    # Test direct relationships
    assert membership.team == team, "Membership should reference correct team"
    assert membership.user == employee, "Membership should reference correct user"
    
    # Test reverse relationships
    assert team.memberships.count() == 1, "Team should have exactly one membership"
    assert team.memberships.first().user == employee, "Team's membership should reference correct user"
    
    # Test auto timestamps
    assert membership.joined_at.date() == test_date.date(), "joined_at should be set to current time"

@pytest.mark.unit
@pytest.mark.django_db
def test_prevent_duplicate_team_membership(team, employee):
    """
    Test uniqueness constraint on TeamMembership.
    Verifies that a user cannot be added to the same team multiple times.
    The model uses unique_together on [team, user].
    """
    # Create first membership
    first = TeamMembership.objects.create(
        team=team,
        user=employee
    )
    assert first.pk is not None, "First membership should be created successfully"
    
    # Try to create duplicate membership
    with pytest.raises(IntegrityError) as exc_info:
        TeamMembership.objects.create(
            team=team,
            user=employee
        )
    assert "unique constraint" in str(exc_info.value).lower() or \
           "unique violation" in str(exc_info.value).lower(), \
           "Should fail specifically due to uniqueness constraint"

# ----------------------
# API tests (Integration)
# ----------------------

@pytest.mark.django_db
@pytest.mark.integration
def test_api_requires_jwt_for_create_team(api):
    """
    Test that team creation API requires authentication.
    An unauthenticated request should return 401 Unauthorized.
    """
    url = reverse('team_manager:team-list-create')
    data = {
        'name': 'Test Team',
        'description': 'A test team'
    }
    res = api.post(url, data, format='json')
    assert res.status_code == status.HTTP_401_UNAUTHORIZED

@pytest.mark.django_db
@pytest.mark.integration
def test_manager_can_create_team(api, manager, monkey_now):
    """
    Test that a manager can create a new team.
    Should:
    1. Allow team creation with valid data
    2. Set the manager as the team's manager
    3. Return 201 Created
    """
    test_date = timezone.now()
    url = reverse('team_manager:team-list-create')
    data = {
        'name': 'Test Team',
        'description': 'A test team',
        'manager': str(manager.id)  # convert UUID to string for request
    }
    _jwt_auth(api, manager)
    res = api.post(url, data, format='json')
    
    # Verify response
    assert res.status_code == status.HTTP_201_CREATED, "Should return 201 Created"
    assert res.data['name'] == 'Test Team', "Should return correct team name"
    assert str(res.data['manager']) == str(manager.id), "Should return correct manager ID"
    
    # Verify database state
    assert Team.objects.count() == 1, "Should create exactly one team"
    team = Team.objects.first()
    assert team.name == 'Test Team', "Should save correct team name"
    assert team.manager == manager, "Should save correct manager reference"
    assert team.created_at.date() == test_date.date(), "Should set correct creation timestamp"

@pytest.mark.django_db
@pytest.mark.integration
def test_add_team_member_permissions(api, team, manager, employee):
    """
    Test the permission levels for adding a team member:
    1. Unauthenticated users should get 401
    2. Non-manager employees should get 403
    3. Team manager should be able to add members
    """
    url = reverse('team_manager:team-members-manage', args=[team.id])
    data = {'user_id': employee.id}

    # Test without authentication
    res = api.post(url, data, format='json')
    assert res.status_code == status.HTTP_401_UNAUTHORIZED, \
        "Unauthenticated requests should return 401"

    # Test as employee (should fail)
    _jwt_auth(api, employee)
    res = api.post(url, data, format='json')
    assert res.status_code == status.HTTP_403_FORBIDDEN, \
        "Non-manager employees should not be able to add team members"

    # Test as manager (should succeed)
    _jwt_auth(api, manager)
    res = api.post(url, data, format='json')
    assert res.status_code == status.HTTP_201_CREATED, \
        "Team manager should be able to add members"
    assert team.memberships.count() == 1, \
        "Should create exactly one membership"
    membership = team.memberships.first()
    assert membership.user == employee, \
        "Membership should be created for the correct employee"
    assert membership.team == team, \
        "Membership should be associated with the correct team"

@pytest.mark.django_db
@pytest.mark.integration
def test_remove_team_member_permissions(api, team, manager, employee):
    """
    Test permission levels for removing team members:
    1. Non-manager employees cannot remove members (403)
    2. Team manager can remove members (204)
    """
    # Setup: Add member to team
    membership = TeamMembership.objects.create(team=team, user=employee)
    assert membership.pk is not None, "Setup: Failed to create test membership"
    
    url = reverse('team_manager:team-members-manage', args=[team.id])
    data = {'user_id': str(employee.id)}

    # Test as employee (should fail)
    _jwt_auth(api, employee)
    res = api.delete(url, data, format='json')
    assert res.status_code == status.HTTP_403_FORBIDDEN, \
        "Non-manager employees should not be able to remove team members"
    assert team.memberships.filter(user=employee).exists(), \
        "Membership should still exist after failed removal attempt"

    # Test as manager (should succeed)
    _jwt_auth(api, manager)
    res = api.delete(url, data, format='json')
    assert res.status_code == status.HTTP_204_NO_CONTENT, \
        "Manager should be able to remove team members"
    assert not team.memberships.filter(user=employee).exists(), \
        "Membership should be deleted after successful removal"

@pytest.mark.django_db
@pytest.mark.integration
def test_list_team_members_authentication(api, team, manager, employee):
    """
    Test authentication requirements for listing team members:
    1. Unauthenticated requests should be rejected (401)
    2. Authenticated manager can list members (200)
    3. Response format and data correctness
    """
    # Setup: Add member to team
    membership = TeamMembership.objects.create(team=team, user=employee)
    assert membership.pk is not None, "Setup: Failed to create test membership"
    
    # Teams are listed via the team-list-create endpoint, which includes members
    url = reverse('team_manager:team-list-create')

    # Test without authentication
    res = api.get(url)
    assert res.status_code == status.HTTP_401_UNAUTHORIZED, \
        "Unauthenticated requests should return 401"

    # Test as manager
    _jwt_auth(api, manager)
    res = api.get(url)
    assert res.status_code == status.HTTP_200_OK, \
        "Authenticated manager should be able to list teams with members"
    
    # Verify response data - should be a list of teams
    assert isinstance(res.data, list), "Response should be a list of teams"
    assert len(res.data) >= 1, "Should return at least one team"
    
    # Find our team in the response
    our_team = next((t for t in res.data if t['id'] == str(team.id)), None)
    assert our_team is not None, "Response should include the manager's team"
    
    # Verify members are included in the team data
    assert 'members' in our_team, "Team data should include members field"
    assert isinstance(our_team['members'], list), "Members should be a list"
    
    # Check that the employee is in the members list (note: manager is also auto-added as member)
    member_ids = [m['id'] for m in our_team['members']]
    assert str(employee.id) in member_ids, \
        "Response should include the employee as a team member"

@pytest.mark.django_db
@pytest.mark.integration
def test_manager_cannot_be_referent_of_multiple_teams(api, User, monkey_now):
    """
    Test that a manager cannot be the referent (manager) of multiple teams.
    Business rule: Un manager ne peut être référent que d'une seule équipe.
    """
    # Create two managers
    manager1 = create_test_user(User, 'MANAGER', 'manager1')
    manager2 = create_test_user(User, 'MANAGER', 'manager2')
    
    # Manager1 creates their first team - should succeed
    _jwt_auth(api, manager1)
    url = reverse('team_manager:team-list-create')
    data1 = {
        'name': 'First Team',
        'description': 'Manager1 first team',
        'manager': str(manager1.id)
    }
    res1 = api.post(url, data1, format='json')
    assert res1.status_code == status.HTTP_201_CREATED, \
        "Manager should be able to create their first team"
    team1_id = res1.data['id']
    
    # Manager1 tries to create a second team - should FAIL
    data2 = {
        'name': 'Second Team',
        'description': 'Manager1 second team attempt',
        'manager': str(manager1.id)
    }
    res2 = api.post(url, data2, format='json')
    assert res2.status_code == status.HTTP_400_BAD_REQUEST, \
        "Manager should NOT be able to create a second team"
    assert 'manager' in res2.data, \
        "Error should be related to manager field"
    assert 'déjà le référent' in str(res2.data['manager']).lower() or \
           'already' in str(res2.data['manager']).lower(), \
        "Error message should indicate manager is already referent of another team"
    
    # Manager2 creates their own team - should succeed
    _jwt_auth(api, manager2)
    data3 = {
        'name': 'Manager2 Team',
        'description': 'Manager2 team',
        'manager': str(manager2.id)
    }
    res3 = api.post(url, data3, format='json')
    assert res3.status_code == status.HTTP_201_CREATED, \
        "Different manager should be able to create their own team"
    
    # Verify only 2 teams exist in database
    assert Team.objects.count() == 2, \
        "Should have exactly 2 teams (manager1's first team + manager2's team)"
    
    # Try to update team1 to have manager2 as referent - should FAIL
    _jwt_auth(api, manager1)
    update_url = reverse('team_manager:team-detail', args=[team1_id])
    update_data = {
        'manager': str(manager2.id)
    }
    res4 = api.put(update_url, update_data, format='json')
    assert res4.status_code == status.HTTP_400_BAD_REQUEST, \
        "Should NOT be able to reassign team to a manager who is already referent of another team"
    assert 'manager' in res4.data, \
        "Error should be related to manager field"

# ----------------------
# Additional Model Tests
# ----------------------

@pytest.mark.unit
@pytest.mark.django_db
def test_team_membership_str_method(team, employee):
    """
    Test TeamMembership model's string representation.
    Should format as: 'First Last in Team Name'
    """
    membership = TeamMembership.objects.create(team=team, user=employee)
    expected = f'{employee.first_name} {employee.last_name} in {team.name}'
    assert str(membership) == expected, \
        "TeamMembership string representation should include user name and team name"

@pytest.mark.unit
@pytest.mark.django_db
def test_team_validation_manager_role(User, manager):
    """
    Test that team validation fails when manager doesn't have MANAGER role.
    """
    # Create a non-manager user
    employee = create_test_user(User, 'EMPLOYEE', 'non_manager')
    
    # Try to create team with employee as manager - should fail validation
    with pytest.raises(ValidationError) as exc_info:
        team = Team(
            name='Invalid Team',
            description='Team with invalid manager',
            manager=employee
        )
        team.full_clean()  # This triggers validation
    
    assert 'Team manager must have MANAGER role' in str(exc_info.value), \
        "Should raise validation error about manager role"

@pytest.mark.unit
@pytest.mark.django_db
def test_team_clean_method_existing_team(User, team):
    """
    Test that clean() method prevents manager from being referent of multiple teams.
    """
    # Try to create another team with the same manager
    with pytest.raises(ValidationError) as exc_info:
        new_team = Team(
            name='Another Team',
            description='Attempt to create second team',
            manager=team.manager
        )
        new_team.clean()
    
    assert 'déjà le référent' in str(exc_info.value).lower() or \
           'already' in str(exc_info.value).lower(), \
        "Should raise validation error about manager already being referent"

# ----------------------
# Additional View Tests
# ----------------------

@pytest.mark.django_db
@pytest.mark.integration
def test_employee_can_list_only_their_team(api, User, team, other_employee):
    """
    Test that an employee can only see their own team when listing teams.
    Covers employee-specific GET logic in TeamListCreateView.
    """
    # Create another manager and their team
    manager2 = create_test_user(User, 'MANAGER', 'manager2')
    team2 = Team.objects.create(
        name='Other Team',
        description='Another team',
        manager=manager2
    )
    
    # Add other_employee to team2
    TeamMembership.objects.create(team=team2, user=other_employee)
    
    # Authenticate as other_employee and list teams
    _jwt_auth(api, other_employee)
    url = reverse('team_manager:team-list-create')
    res = api.get(url)
    
    assert res.status_code == status.HTTP_200_OK, \
        "Employee should be able to list teams"
    assert isinstance(res.data, list), "Response should be a list"
    assert len(res.data) == 1, \
        "Employee should only see their own team"
    assert res.data[0]['id'] == str(team2.id), \
        "Employee should see only team2, not team"

@pytest.mark.django_db
@pytest.mark.integration
def test_employee_without_team_gets_empty_list(api, User):
    """
    Test that an employee without a team receives an empty list.
    Covers the early return path in TeamListCreateView GET for employees.
    """
    # Create employee without team membership
    employee = create_test_user(User, 'EMPLOYEE', 'lonely_employee')
    
    _jwt_auth(api, employee)
    url = reverse('team_manager:team-list-create')
    res = api.get(url)
    
    assert res.status_code == status.HTTP_200_OK, \
        "Request should succeed"
    assert res.data == [], \
        "Employee without team should get empty list"

@pytest.mark.django_db
@pytest.mark.integration
def test_superuser_must_provide_manager_on_create(api, User):
    """
    Test that superuser must explicitly provide manager when creating a team.
    Covers the superuser-specific validation in TeamListCreateView POST.
    """
    # Create a superuser
    superuser = User.objects.create_superuser(
        username='superadmin',
        email='superadmin@example.com',
        password='super123!',
        first_name='Super',
        last_name='Admin',
        phone='999'
    )
    
    _jwt_auth(api, superuser)
    url = reverse('team_manager:team-list-create')
    
    # Try to create team without specifying manager
    data = {
        'name': 'Test Team',
        'description': 'Team without manager'
    }
    res = api.post(url, data, format='json')
    
    assert res.status_code == status.HTTP_400_BAD_REQUEST, \
        "Should fail when superuser doesn't provide manager"
    assert 'manager' in res.data, \
        "Error should be about manager field"
    assert 'required' in str(res.data['manager']).lower(), \
        "Error should indicate manager is required"

@pytest.mark.django_db
@pytest.mark.integration
def test_update_team_with_manager_change(api, User, team):
    """
    Test updating a team with a new manager ensures new manager becomes member.
    Covers the manager change logic in TeamDetailView PUT.
    """
    # Create a new manager
    new_manager = create_test_user(User, 'MANAGER', 'new_manager')
    
    _jwt_auth(api, team.manager)
    url = reverse('team_manager:team-detail', args=[team.id])
    
    # Update team with new manager
    data = {
        'name': team.name,
        'description': team.description,
        'manager': str(new_manager.id)
    }
    res = api.put(url, data, format='json')
    
    assert res.status_code == status.HTTP_200_OK, \
        "Manager should be able to update team with new manager"
    
    # Verify new manager is in team members
    team.refresh_from_db()
    assert team.manager == new_manager, \
        "Team manager should be updated"
    assert TeamMembership.objects.filter(team=team, user=new_manager).exists(), \
        "New manager should be added as team member"

@pytest.mark.django_db
@pytest.mark.integration
def test_delete_team_requires_being_team_manager(api, User, team):
    """
    Test that only the specific team's manager can delete it (not just any manager).
    Covers DELETE permission check in TeamDetailView.
    """
    # Create another manager
    other_manager = create_test_user(User, 'MANAGER', 'other_manager')
    
    url = reverse('team_manager:team-detail', args=[team.id])
    
    # Try to delete as other manager (not the team's manager)
    _jwt_auth(api, other_manager)
    res = api.delete(url)
    
    assert res.status_code == status.HTTP_403_FORBIDDEN, \
        "Other managers should not be able to delete team"
    
    # Verify team still exists
    assert Team.objects.filter(id=team.id).exists(), \
        "Team should still exist after failed delete attempt"
    
    # Now delete as the actual team manager
    _jwt_auth(api, team.manager)
    res = api.delete(url)
    
    assert res.status_code == status.HTTP_204_NO_CONTENT, \
        "Team's manager should be able to delete team"
    assert not Team.objects.filter(id=team.id).exists(), \
        "Team should be deleted"

@pytest.mark.django_db
@pytest.mark.integration
def test_add_member_already_in_team_returns_200(api, team, manager, employee):
    """
    Test that adding a member who is already in the team returns 200 with existing membership.
    Covers the early return path in TeamMembersView POST.
    """
    # First add the employee
    membership = TeamMembership.objects.create(team=team, user=employee)
    
    _jwt_auth(api, manager)
    url = reverse('team_manager:team-members-manage', args=[team.id])
    data = {'user_id': str(employee.id)}
    
    # Try to add again
    res = api.post(url, data, format='json')
    
    assert res.status_code == status.HTTP_200_OK, \
        "Should return 200 when member already exists in team"
    assert res.data['id'] == str(membership.id), \
        "Should return existing membership"

@pytest.mark.django_db
@pytest.mark.integration
def test_add_member_removes_from_other_teams(api, User, team, manager, employee):
    """
    Test that adding a member to a team removes them from other teams.
    Covers the team membership cleanup logic in TeamMembersView POST.
    """
    # Create another team with employee as member
    manager2 = create_test_user(User, 'MANAGER', 'manager2')
    team2 = Team.objects.create(
        name='Team 2',
        description='Second team',
        manager=manager2
    )
    old_membership = TeamMembership.objects.create(team=team2, user=employee)
    
    assert TeamMembership.objects.filter(team=team2, user=employee).exists(), \
        "Setup: employee should be in team2"
    
    # Add employee to team1 (should remove from team2)
    _jwt_auth(api, manager)
    url = reverse('team_manager:team-members-manage', args=[team.id])
    data = {'user_id': str(employee.id)}
    res = api.post(url, data, format='json')
    
    assert res.status_code == status.HTTP_201_CREATED, \
        "Should successfully add member to new team"
    assert TeamMembership.objects.filter(team=team, user=employee).exists(), \
        "Employee should be in team1"
    assert not TeamMembership.objects.filter(team=team2, user=employee).exists(), \
        "Employee should be removed from team2"

@pytest.mark.django_db
@pytest.mark.integration
def test_add_member_missing_user_id(api, team, manager):
    """
    Test that adding a member without user_id returns 400.
    Covers the validation check in TeamMembersView POST.
    """
    _jwt_auth(api, manager)
    url = reverse('team_manager:team-members-manage', args=[team.id])
    
    # Send request without user_id
    res = api.post(url, {}, format='json')
    
    assert res.status_code == status.HTTP_400_BAD_REQUEST, \
        "Should return 400 when user_id is missing"
    assert 'user_id' in str(res.data).lower() or 'error' in str(res.data).lower(), \
        "Error should mention user_id"

@pytest.mark.django_db
@pytest.mark.integration
def test_remove_member_missing_user_id(api, team, manager):
    """
    Test that removing a member without user_id returns 400.
    Covers the validation check in TeamMembersView DELETE.
    """
    _jwt_auth(api, manager)
    url = reverse('team_manager:team-members-manage', args=[team.id])
    
    # Send request without user_id
    res = api.delete(url, {}, format='json')
    
    assert res.status_code == status.HTTP_400_BAD_REQUEST, \
        "Should return 400 when user_id is missing"
    assert 'user_id' in str(res.data).lower() or 'error' in str(res.data).lower(), \
        "Error should mention user_id"

@pytest.mark.django_db
@pytest.mark.integration
def test_add_member_invalid_user_id(api, team, manager):
    """
    Test that adding a member with invalid user_id returns 404.
    """
    _jwt_auth(api, manager)
    url = reverse('team_manager:team-members-manage', args=[team.id])
    
    # Use a non-existent UUID
    fake_uuid = '00000000-0000-0000-0000-000000000000'
    data = {'user_id': fake_uuid}
    res = api.post(url, data, format='json')
    
    assert res.status_code == status.HTTP_404_NOT_FOUND, \
        "Should return 404 when user doesn't exist"

@pytest.mark.django_db
@pytest.mark.integration
def test_remove_member_invalid_user_id(api, team, manager):
    """
    Test that removing a member with invalid user_id returns 404.
    """
    _jwt_auth(api, manager)
    url = reverse('team_manager:team-members-manage', args=[team.id])
    
    # Use a non-existent UUID
    fake_uuid = '00000000-0000-0000-0000-000000000000'
    data = {'user_id': fake_uuid}
    res = api.delete(url, data, format='json')
    
    assert res.status_code == status.HTTP_404_NOT_FOUND, \
        "Should return 404 when membership doesn't exist"

# ----------------------
# Permission Tests
# ----------------------

@pytest.mark.django_db
@pytest.mark.integration
def test_permission_manager_can_update_any_team(api, User, team):
    """
    Test that any manager (not just team's manager) can update a team.
    Covers the PUT/PATCH permission logic in IsTeamManagerOrSuperuser.
    """
    # Create another manager (not the team's manager)
    other_manager = create_test_user(User, 'MANAGER', 'other_manager')
    
    _jwt_auth(api, other_manager)
    url = reverse('team_manager:team-detail', args=[team.id])
    
    # Try to update team
    data = {
        'name': 'Updated Name',
        'description': 'Updated by other manager'
    }
    res = api.put(url, data, format='json')
    
    assert res.status_code == status.HTTP_200_OK, \
        "Any manager should be able to update any team"
    
    team.refresh_from_db()
    assert team.name == 'Updated Name', \
        "Team name should be updated"

@pytest.mark.django_db
@pytest.mark.integration
def test_permission_employee_cannot_update_team(api, team, employee):
    """
    Test that employees cannot update teams.
    Covers the permission check for non-managers in PUT requests.
    """
    _jwt_auth(api, employee)
    url = reverse('team_manager:team-detail', args=[team.id])
    
    data = {
        'name': 'Attempt Update',
        'description': 'Employee trying to update'
    }
    res = api.put(url, data, format='json')
    
    assert res.status_code == status.HTTP_403_FORBIDDEN, \
        "Employees should not be able to update teams"

@pytest.mark.django_db
@pytest.mark.integration
def test_permission_superuser_can_delete_any_team(api, User, team):
    """
    Test that superuser can delete any team.
    Covers superuser bypass in IsTeamManagerOrSuperuser.
    """
    # Create a superuser
    superuser = User.objects.create_superuser(
        username='superadmin',
        email='superadmin@example.com',
        password='super123!',
        first_name='Super',
        last_name='Admin',
        phone='888'
    )
    
    _jwt_auth(api, superuser)
    url = reverse('team_manager:team-detail', args=[team.id])
    res = api.delete(url)
    
    assert res.status_code == status.HTTP_204_NO_CONTENT, \
        "Superuser should be able to delete any team"
    assert not Team.objects.filter(id=team.id).exists(), \
        "Team should be deleted"

@pytest.mark.django_db
@pytest.mark.integration
def test_permission_superuser_can_manage_members(api, User, team, employee):
    """
    Test that superuser can add/remove members from any team.
    Covers superuser check in TeamMembersView.
    """
    # Create a superuser
    superuser = User.objects.create_superuser(
        username='superadmin',
        email='superadmin@example.com',
        password='super123!',
        first_name='Super',
        last_name='Admin',
        phone='777'
    )
    
    _jwt_auth(api, superuser)
    url = reverse('team_manager:team-members-manage', args=[team.id])
    
    # Add member as superuser
    data = {'user_id': str(employee.id)}
    res = api.post(url, data, format='json')
    assert res.status_code == status.HTTP_201_CREATED, \
        "Superuser should be able to add members"
    
    # Remove member as superuser
    res = api.delete(url, data, format='json')
    assert res.status_code == status.HTTP_204_NO_CONTENT, \
        "Superuser should be able to remove members"

# ----------------------
# Serializer Tests
# ----------------------

@pytest.mark.unit
@pytest.mark.django_db
def test_team_serializer_validates_manager_role(User, manager):
    """
    Test that TeamSerializer validates manager has MANAGER role.
    Covers the validate_manager method in TeamSerializer.
    """
    from team_manager.serializers import TeamSerializer
    
    # Create a non-manager user
    employee = create_test_user(User, 'EMPLOYEE', 'non_manager_user')
    
    # Try to create team with employee as manager
    data = {
        'name': 'Invalid Team',
        'description': 'Team with non-manager',
        'manager': employee.id
    }
    
    serializer = TeamSerializer(data=data)
    assert not serializer.is_valid(), \
        "Serializer should not be valid with non-manager as manager"
    assert 'manager' in serializer.errors, \
        "Error should be on manager field"
    assert 'MANAGER role' in str(serializer.errors['manager']), \
        "Error should mention MANAGER role requirement"

@pytest.mark.unit
@pytest.mark.django_db
def test_team_with_members_serializer_includes_members(team, employee):
    """
    Test that TeamWithMembersSerializer includes member information.
    Covers the get_members method in TeamWithMembersSerializer.
    """
    from team_manager.serializers import TeamWithMembersSerializer
    
    # Add employee to team
    TeamMembership.objects.create(team=team, user=employee)
    
    # Prefetch memberships as done in the view
    team.prefetched_memberships = list(
        team.memberships.select_related('user').filter(user__is_active=True)
    )
    
    serializer = TeamWithMembersSerializer(team)
    data = serializer.data
    
    assert 'members' in data, \
        "Serialized data should include members field"
    assert isinstance(data['members'], list), \
        "Members should be a list"
    assert len(data['members']) >= 1, \
        "Should include at least the employee"
    
    # Check that employee is in members
    member_ids = [m['id'] for m in data['members']]
    assert str(employee.id) in member_ids, \
        "Employee should be in members list"

@pytest.mark.unit
@pytest.mark.django_db
def test_team_with_members_serializer_filters_inactive_users(User, team, employee):
    """
    Test that TeamWithMembersSerializer only includes active users.
    """
    from team_manager.serializers import TeamWithMembersSerializer
    
    # Create an inactive user
    inactive_user = create_test_user(User, 'EMPLOYEE', 'inactive_user')
    inactive_user.is_active = False
    inactive_user.save()
    
    # Add both users to team
    TeamMembership.objects.create(team=team, user=employee)
    TeamMembership.objects.create(team=team, user=inactive_user)
    
    # Prefetch memberships
    team.prefetched_memberships = list(
        team.memberships.select_related('user').filter(user__is_active=True)
    )
    
    serializer = TeamWithMembersSerializer(team)
    data = serializer.data
    
    member_ids = [m['id'] for m in data['members']]
    assert str(employee.id) in member_ids, \
        "Active employee should be in members"
    assert str(inactive_user.id) not in member_ids, \
        "Inactive user should not be in members"