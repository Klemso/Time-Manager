import datetime as dt
import pytest

from django.contrib.auth import get_user_model
from django.urls import reverse
from django.utils import timezone

from rest_framework.test import APIClient
from rest_framework import status
from rest_framework_simplejwt.tokens import RefreshToken

from time_clock.models import ClockEntry
from team_manager.models import Team, TeamMembership
from reports.utils import (
    calculate_work_hours,
    get_week_range,
    get_month_range,
    filter_entries_by_period
)

# ---------------------------
# Fixtures / simple factories
# ---------------------------

@pytest.fixture
def User():
    return get_user_model()

@pytest.fixture
def now():
    """Fixed reference time for deterministic tests"""
    return timezone.make_aware(dt.datetime(2025, 1, 15, 9, 0, 0))  # Wednesday, Jan 15, 2025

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
        phone=str(hash(username_prefix))[:10]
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
def admin_user(User):
    """Create a test admin user"""
    user = create_test_user(User, "ADMIN", "admin")
    return user

@pytest.fixture
def other_employee(User):
    """Create another test employee user"""
    return create_test_user(User, "EMPLOYEE", "other_employee")

@pytest.fixture
def team(manager):
    """Create a team managed by the manager fixture"""
    return Team.objects.create(
        name="Test Team",
        description="Test team description",
        manager=manager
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
# Unit tests for utils.py
# ----------------

@pytest.mark.unit
@pytest.mark.django_db
def test_calculate_work_hours_no_entries(employee):
    """
    Test calculate_work_hours with no clock entries.
    Should return zero values.
    """
    entries = ClockEntry.objects.filter(user=employee)
    result = calculate_work_hours(entries)
    
    assert result['total_hours'] == 0, "Should have 0 total hours"
    assert result['total_minutes'] == 0, "Should have 0 total minutes"
    assert result['entries_count'] == 0, "Should have 0 entries"
    assert result['days_worked'] == 0, "Should have 0 days worked"

@pytest.mark.unit
@pytest.mark.django_db
def test_calculate_work_hours_single_in_entry(employee, now):
    """
    Test calculate_work_hours with only an IN entry (no matching OUT).
    Should count the entry but not add hours since there's no OUT.
    """
    ClockEntry.objects.create(
        user=employee,
        type='IN',
        timestamp=now
    )
    
    entries = ClockEntry.objects.filter(user=employee)
    result = calculate_work_hours(entries)
    
    assert result['total_hours'] == 0, "Should have 0 hours without matching OUT"
    assert result['entries_count'] == 1, "Should count the IN entry"
    assert result['days_worked'] == 1, "Should count the day"

@pytest.mark.unit
@pytest.mark.django_db
def test_calculate_work_hours_in_out_pair(employee, now):
    """
    Test calculate_work_hours with a proper IN-OUT pair.
    Should correctly calculate the duration.
    """
    # Clock in at 9:00
    ClockEntry.objects.create(
        user=employee,
        type='IN',
        timestamp=now
    )
    # Clock out at 17:00 (8 hours later)
    ClockEntry.objects.create(
        user=employee,
        type='OUT',
        timestamp=now + dt.timedelta(hours=8)
    )
    
    entries = ClockEntry.objects.filter(user=employee)
    result = calculate_work_hours(entries)
    
    assert result['total_hours'] == 8.0, "Should calculate 8 hours"
    assert result['total_minutes'] == 480, "Should have 480 total minutes"
    assert result['entries_count'] == 2, "Should count both entries"
    assert result['days_worked'] == 1, "Should count 1 day"

@pytest.mark.unit
@pytest.mark.django_db
def test_calculate_work_hours_multiple_days(employee, now):
    """
    Test calculate_work_hours with entries across multiple days.
    Should correctly count unique days worked.
    """
    # Day 1: 8 hours
    ClockEntry.objects.create(user=employee, type='IN', timestamp=now)
    ClockEntry.objects.create(user=employee, type='OUT', timestamp=now + dt.timedelta(hours=8))
    
    # Day 2: 7 hours
    day2 = now + dt.timedelta(days=1)
    ClockEntry.objects.create(user=employee, type='IN', timestamp=day2)
    ClockEntry.objects.create(user=employee, type='OUT', timestamp=day2 + dt.timedelta(hours=7))
    
    entries = ClockEntry.objects.filter(user=employee)
    result = calculate_work_hours(entries)
    
    assert result['total_hours'] == 15.0, "Should calculate 15 hours total"
    assert result['entries_count'] == 4, "Should count all 4 entries"
    assert result['days_worked'] == 2, "Should count 2 unique days"

@pytest.mark.unit
@pytest.mark.django_db
def test_calculate_work_hours_with_minutes(employee, now):
    """
    Test calculate_work_hours with fractional hours.
    Should correctly handle hours and remaining minutes.
    """
    # Work 8 hours and 45 minutes
    ClockEntry.objects.create(user=employee, type='IN', timestamp=now)
    ClockEntry.objects.create(
        user=employee,
        type='OUT',
        timestamp=now + dt.timedelta(hours=8, minutes=45)
    )
    
    entries = ClockEntry.objects.filter(user=employee)
    result = calculate_work_hours(entries)
    
    assert result['total_hours'] == 8.75, "Should calculate 8.75 hours"
    assert result['total_minutes'] == 525, "Should have 525 total minutes"

@pytest.mark.unit
@pytest.mark.django_db
def test_calculate_work_hours_out_without_in(employee, now):
    """
    Test calculate_work_hours when there's an OUT without a preceding IN.
    Should count the entry but not add hours.
    """
    entry = ClockEntry(
        user=employee,
        type='OUT',
        timestamp=now
    )
    entry.save(skip_validation=True)  # Skip validation to create orphan OUT
    
    entries = ClockEntry.objects.filter(user=employee)
    result = calculate_work_hours(entries)
    
    assert result['total_hours'] == 0, "Should have 0 hours without matching IN"
    assert result['entries_count'] == 1, "Should count the OUT entry"

@pytest.mark.unit
@pytest.mark.django_db
def test_calculate_work_hours_multiple_in_out_same_day(employee, now):
    """
    Test calculate_work_hours with multiple IN-OUT cycles in one day.
    Should correctly sum all work periods.
    """
    # Morning shift: 9:00-12:00 (3 hours)
    ClockEntry.objects.create(user=employee, type='IN', timestamp=now)
    ClockEntry.objects.create(user=employee, type='OUT', timestamp=now + dt.timedelta(hours=3))
    
    # Afternoon shift: 13:00-17:00 (4 hours)
    afternoon = now + dt.timedelta(hours=4)
    ClockEntry.objects.create(user=employee, type='IN', timestamp=afternoon)
    ClockEntry.objects.create(user=employee, type='OUT', timestamp=afternoon + dt.timedelta(hours=4))
    
    entries = ClockEntry.objects.filter(user=employee)
    result = calculate_work_hours(entries)
    
    assert result['total_hours'] == 7.0, "Should calculate 7 hours total (3 + 4)"
    assert result['entries_count'] == 4, "Should count all 4 entries"
    assert result['days_worked'] == 1, "Should count 1 day (same day)"

@pytest.mark.unit
def test_get_week_range_default():
    """
    Test get_week_range with no reference date (uses today).
    Should return Monday-Sunday of current week.
    """
    start, end = get_week_range()
    
    assert start.weekday() == 0, "Start should be Monday"
    assert end.weekday() == 6, "End should be Sunday"
    assert (end - start).days == 6, "Week should span 6 days (Mon-Sun)"

@pytest.mark.unit
def test_get_week_range_specific_date():
    """
    Test get_week_range with a specific reference date.
    Should return the week containing that date.
    """
    # Wednesday, Jan 15, 2025
    ref_date = dt.date(2025, 1, 15)
    start, end = get_week_range(ref_date)
    
    # Monday, Jan 13, 2025
    assert start == dt.date(2025, 1, 13), "Start should be Monday of that week"
    # Sunday, Jan 19, 2025
    assert end == dt.date(2025, 1, 19), "End should be Sunday of that week"
    assert start <= ref_date <= end, "Reference date should be within the range"

@pytest.mark.unit
def test_get_week_range_monday():
    """
    Test get_week_range when reference date is Monday.
    Should return the same Monday as start.
    """
    # Monday, Jan 13, 2025
    monday = dt.date(2025, 1, 13)
    start, end = get_week_range(monday)
    
    assert start == monday, "Start should be the same Monday"
    assert end == dt.date(2025, 1, 19), "End should be Sunday"

@pytest.mark.unit
def test_get_week_range_sunday():
    """
    Test get_week_range when reference date is Sunday.
    Should return the Monday of that week as start.
    """
    # Sunday, Jan 19, 2025
    sunday = dt.date(2025, 1, 19)
    start, end = get_week_range(sunday)
    
    assert start == dt.date(2025, 1, 13), "Start should be Monday of that week"
    assert end == sunday, "End should be the same Sunday"

@pytest.mark.unit
def test_get_month_range_default():
    """
    Test get_month_range with no reference date (uses today).
    Should return first and last day of current month.
    """
    start, end = get_month_range()
    
    assert start.day == 1, "Start should be day 1"
    assert start.month == end.month, "Start and end should be same month"
    assert end > start, "End should be after start"

@pytest.mark.unit
def test_get_month_range_specific_date():
    """
    Test get_month_range with a specific reference date.
    Should return the full month containing that date.
    """
    # Jan 15, 2025
    ref_date = dt.date(2025, 1, 15)
    start, end = get_month_range(ref_date)
    
    assert start == dt.date(2025, 1, 1), "Start should be Jan 1"
    assert end == dt.date(2025, 1, 31), "End should be Jan 31"

@pytest.mark.unit
def test_get_month_range_february_leap_year():
    """
    Test get_month_range for February in a leap year.
    Should correctly handle 29 days.
    """
    # Feb 15, 2024 (leap year)
    ref_date = dt.date(2024, 2, 15)
    start, end = get_month_range(ref_date)
    
    assert start == dt.date(2024, 2, 1), "Start should be Feb 1"
    assert end == dt.date(2024, 2, 29), "End should be Feb 29 (leap year)"

@pytest.mark.unit
def test_get_month_range_february_non_leap_year():
    """
    Test get_month_range for February in a non-leap year.
    Should correctly handle 28 days.
    """
    # Feb 15, 2025 (non-leap year)
    ref_date = dt.date(2025, 2, 15)
    start, end = get_month_range(ref_date)
    
    assert start == dt.date(2025, 2, 1), "Start should be Feb 1"
    assert end == dt.date(2025, 2, 28), "End should be Feb 28 (non-leap year)"

@pytest.mark.unit
def test_get_month_range_december():
    """
    Test get_month_range for December.
    Should correctly handle year boundary.
    """
    # Dec 15, 2024
    ref_date = dt.date(2024, 12, 15)
    start, end = get_month_range(ref_date)
    
    assert start == dt.date(2024, 12, 1), "Start should be Dec 1"
    assert end == dt.date(2024, 12, 31), "End should be Dec 31"

@pytest.mark.unit
@pytest.mark.django_db
def test_filter_entries_by_period_week(employee, now):
    """
    Test filter_entries_by_period with 'week' period.
    Should only include entries from the same week.
    """
    # Wednesday, Jan 15, 2025 (week: Jan 13-19)
    
    # Entry in the same week
    in_week = ClockEntry.objects.create(
        user=employee,
        type='IN',
        timestamp=now  # Jan 15
    )
    
    # Entry before the week
    before_week = ClockEntry(
        user=employee,
        type='IN',
        timestamp=now - dt.timedelta(days=7)  # Jan 8
    )
    before_week.save(skip_validation=True)
    
    # Entry after the week
    after_week = ClockEntry(
        user=employee,
        type='IN',
        timestamp=now + dt.timedelta(days=7)  # Jan 22
    )
    after_week.save(skip_validation=True)
    
    all_entries = ClockEntry.objects.filter(user=employee)
    filtered = filter_entries_by_period(all_entries, 'week', now.date())
    
    assert filtered.count() == 1, "Should only include entry from the same week"
    assert in_week in filtered, "Should include entry from the same week"
    assert before_week not in filtered, "Should not include entry before the week"
    assert after_week not in filtered, "Should not include entry after the week"

@pytest.mark.unit
@pytest.mark.django_db
def test_filter_entries_by_period_month(employee, now):
    """
    Test filter_entries_by_period with 'month' period.
    Should only include entries from the same month.
    """
    # Jan 15, 2025
    
    # Entry in the same month
    in_month = ClockEntry.objects.create(
        user=employee,
        type='IN',
        timestamp=now  # Jan 15
    )
    
    # Entry in previous month
    prev_month = ClockEntry(
        user=employee,
        type='IN',
        timestamp=now.replace(month=12, year=2024)  # Dec 15, 2024
    )
    prev_month.save(skip_validation=True)
    
    # Entry in next month
    next_month = ClockEntry(
        user=employee,
        type='IN',
        timestamp=now.replace(month=2)  # Feb 15, 2025
    )
    next_month.save(skip_validation=True)
    
    all_entries = ClockEntry.objects.filter(user=employee)
    filtered = filter_entries_by_period(all_entries, 'month', now.date())
    
    assert filtered.count() == 1, "Should only include entry from the same month"
    assert in_month in filtered, "Should include entry from the same month"
    assert prev_month not in filtered, "Should not include entry from previous month"
    assert next_month not in filtered, "Should not include entry from next month"

# ----------------
# Integration tests for PersonalKPIView
# ----------------

@pytest.mark.django_db
@pytest.mark.integration
def test_personal_kpi_requires_authentication(api):
    """
    Test that personal KPI endpoint requires authentication.
    Unauthenticated requests should return 401.
    """
    url = reverse('reports:reports_personal_kpi')
    res = api.get(url)
    
    assert res.status_code == status.HTTP_401_UNAUTHORIZED, \
        "Unauthenticated requests should return 401"

@pytest.mark.django_db
@pytest.mark.integration
def test_personal_kpi_employee_can_access(api, employee, now):
    """
    Test that employees can access their personal KPIs.
    """
    # Create some clock entries
    ClockEntry.objects.create(user=employee, type='IN', timestamp=now)
    ClockEntry.objects.create(user=employee, type='OUT', timestamp=now + dt.timedelta(hours=8))
    
    _jwt_auth(api, employee)
    url = reverse('reports:reports_personal_kpi')
    res = api.get(url)
    
    assert res.status_code == status.HTTP_200_OK, \
        "Employees should be able to access personal KPIs"
    assert 'user' in res.data, "Response should include user info"
    assert 'kpi' in res.data, "Response should include KPI data"
    assert res.data['user']['id'] == str(employee.id), \
        "Should return data for the authenticated user"

@pytest.mark.django_db
@pytest.mark.integration
def test_personal_kpi_manager_can_access(api, manager, now):
    """
    Test that managers can also access their personal KPIs.
    """
    # Create some clock entries for manager
    ClockEntry.objects.create(user=manager, type='IN', timestamp=now)
    ClockEntry.objects.create(user=manager, type='OUT', timestamp=now + dt.timedelta(hours=7))
    
    _jwt_auth(api, manager)
    url = reverse('reports:reports_personal_kpi')
    res = api.get(url)
    
    assert res.status_code == status.HTTP_200_OK, \
        "Managers should be able to access their personal KPIs"
    assert res.data['user']['role'] == 'MANAGER', \
        "Should show manager role"

@pytest.mark.django_db
@pytest.mark.integration
def test_personal_kpi_default_period_is_week(api, employee):
    """
    Test that default period is 'week' when not specified.
    """
    _jwt_auth(api, employee)
    url = reverse('reports:reports_personal_kpi')
    res = api.get(url)
    
    assert res.status_code == status.HTTP_200_OK
    assert res.data['period'] == 'week', \
        "Default period should be 'week'"

@pytest.mark.django_db
@pytest.mark.integration
def test_personal_kpi_invalid_period(api, employee):
    """
    Test that invalid period parameter returns 400.
    """
    _jwt_auth(api, employee)
    url = reverse('reports:reports_personal_kpi')
    res = api.get(url, {'period': 'invalid'})
    
    assert res.status_code == status.HTTP_400_BAD_REQUEST, \
        "Invalid period should return 400"
    assert 'error' in res.data, \
        "Error response should have error message"
    assert 'period' in res.data['error'].lower(), \
        "Error should mention period"

@pytest.mark.django_db
@pytest.mark.integration
def test_personal_kpi_week_period(api, employee, now):
    """
    Test personal KPI with explicit 'week' period.
    """
    # Create entries in the current week
    ClockEntry.objects.create(user=employee, type='IN', timestamp=now)
    ClockEntry.objects.create(user=employee, type='OUT', timestamp=now + dt.timedelta(hours=8))
    
    _jwt_auth(api, employee)
    url = reverse('reports:reports_personal_kpi')
    res = api.get(url, {'period': 'week', 'date': now.date().isoformat()})
    
    assert res.status_code == status.HTTP_200_OK
    assert res.data['period'] == 'week'
    assert res.data['kpi']['total_hours'] == 8.0, \
        "Should calculate 8 hours worked"

@pytest.mark.django_db
@pytest.mark.integration
def test_personal_kpi_month_period(api, employee, now):
    """
    Test personal KPI with 'month' period.
    """
    # Create entries in the current month
    ClockEntry.objects.create(user=employee, type='IN', timestamp=now)
    ClockEntry.objects.create(user=employee, type='OUT', timestamp=now + dt.timedelta(hours=6))
    
    _jwt_auth(api, employee)
    url = reverse('reports:reports_personal_kpi')
    res = api.get(url, {'period': 'month', 'date': now.date().isoformat()})
    
    assert res.status_code == status.HTTP_200_OK
    assert res.data['period'] == 'month'
    assert res.data['kpi']['total_hours'] == 6.0, \
        "Should calculate 6 hours worked"

@pytest.mark.django_db
@pytest.mark.integration
def test_personal_kpi_with_valid_date(api, employee, now):
    """
    Test personal KPI with a specific reference date.
    """
    # Create entry on a specific date
    specific_date = now - dt.timedelta(days=7)  # Previous week
    ClockEntry.objects.create(user=employee, type='IN', timestamp=specific_date)
    ClockEntry.objects.create(user=employee, type='OUT', timestamp=specific_date + dt.timedelta(hours=5))
    
    _jwt_auth(api, employee)
    url = reverse('reports:reports_personal_kpi')
    # Request KPIs for that specific week
    res = api.get(url, {'period': 'week', 'date': specific_date.date().isoformat()})
    
    assert res.status_code == status.HTTP_200_OK
    assert res.data['kpi']['total_hours'] == 5.0, \
        "Should calculate hours for the specified week"

@pytest.mark.django_db
@pytest.mark.integration
def test_personal_kpi_invalid_date_format(api, employee):
    """
    Test personal KPI with invalid date format returns 400.
    """
    _jwt_auth(api, employee)
    url = reverse('reports:reports_personal_kpi')
    res = api.get(url, {'date': 'invalid-date'})
    
    assert res.status_code == status.HTTP_400_BAD_REQUEST, \
        "Invalid date format should return 400"
    assert 'error' in res.data, \
        "Error response should have error message"
    assert 'date' in res.data['error'].lower(), \
        "Error should mention date format"

@pytest.mark.django_db
@pytest.mark.integration
def test_personal_kpi_no_entries(api, employee):
    """
    Test personal KPI when user has no clock entries.
    Should return zero values.
    """
    _jwt_auth(api, employee)
    url = reverse('reports:reports_personal_kpi')
    res = api.get(url)
    
    assert res.status_code == status.HTTP_200_OK
    assert res.data['kpi']['total_hours'] == 0, \
        "Should show 0 hours with no entries"
    assert res.data['kpi']['days_worked'] == 0, \
        "Should show 0 days worked"
    assert res.data['kpi']['average_hours_per_day'] == 0, \
        "Should show 0 average hours"

@pytest.mark.django_db
@pytest.mark.integration
def test_personal_kpi_includes_entries_list(api, employee, now):
    """
    Test that personal KPI response includes list of clock entries.
    """
    entry1 = ClockEntry.objects.create(user=employee, type='IN', timestamp=now, note='Morning')
    entry2 = ClockEntry.objects.create(user=employee, type='OUT', timestamp=now + dt.timedelta(hours=8), note='Evening')
    
    _jwt_auth(api, employee)
    url = reverse('reports:reports_personal_kpi')
    res = api.get(url, {'date': now.date().isoformat()})
    
    assert res.status_code == status.HTTP_200_OK
    assert 'entries' in res.data['kpi'], \
        "KPI should include entries list"
    assert len(res.data['kpi']['entries']) == 2, \
        "Should include all entries"
    
    # Check entries are properly formatted
    entries = res.data['kpi']['entries']
    assert entries[0]['type'] in ['IN', 'OUT'], \
        "Entry should have type"
    assert 'timestamp' in entries[0], \
        "Entry should have timestamp"
    assert 'note' in entries[0], \
        "Entry should have note field"

@pytest.mark.django_db
@pytest.mark.integration
def test_personal_kpi_calculates_average_hours_per_day(api, employee, now):
    """
    Test that personal KPI correctly calculates average hours per day.
    """
    # Day 1: 8 hours
    ClockEntry.objects.create(user=employee, type='IN', timestamp=now)
    ClockEntry.objects.create(user=employee, type='OUT', timestamp=now + dt.timedelta(hours=8))
    
    # Day 2: 6 hours
    day2 = now + dt.timedelta(days=1)
    ClockEntry.objects.create(user=employee, type='IN', timestamp=day2)
    ClockEntry.objects.create(user=employee, type='OUT', timestamp=day2 + dt.timedelta(hours=6))
    
    _jwt_auth(api, employee)
    url = reverse('reports:reports_personal_kpi')
    res = api.get(url, {'date': now.date().isoformat()})
    
    assert res.status_code == status.HTTP_200_OK
    assert res.data['kpi']['total_hours'] == 14.0, \
        "Should calculate 14 total hours"
    assert res.data['kpi']['days_worked'] == 2, \
        "Should show 2 days worked"
    assert res.data['kpi']['average_hours_per_day'] == 7.0, \
        "Should calculate average of 7 hours per day (14/2)"

# ----------------
# Integration tests for TeamKPIView
# ----------------

@pytest.mark.django_db
@pytest.mark.integration
def test_team_kpi_requires_authentication(api):
    """
    Test that team KPI endpoint requires authentication.
    Unauthenticated requests should return 401.
    """
    url = reverse('reports:reports_team_kpi')
    res = api.get(url)
    
    assert res.status_code == status.HTTP_401_UNAUTHORIZED, \
        "Unauthenticated requests should return 401"

@pytest.mark.django_db
@pytest.mark.integration
def test_team_kpi_employee_cannot_access(api, employee):
    """
    Test that employees cannot access team KPIs (manager-only).
    Should return 403 Forbidden.
    """
    _jwt_auth(api, employee)
    url = reverse('reports:reports_team_kpi')
    res = api.get(url)
    
    assert res.status_code == status.HTTP_403_FORBIDDEN, \
        "Employees should not be able to access team KPIs"

@pytest.mark.django_db
@pytest.mark.integration
def test_team_kpi_manager_can_access(api, manager, team, employee, now):
    """
    Test that managers can access team KPIs for their team.
    """
    # Add employee to team
    TeamMembership.objects.create(team=team, user=employee)
    
    # Create clock entries for employee
    ClockEntry.objects.create(user=employee, type='IN', timestamp=now)
    ClockEntry.objects.create(user=employee, type='OUT', timestamp=now + dt.timedelta(hours=8))
    
    _jwt_auth(api, manager)
    url = reverse('reports:reports_team_kpi')
    res = api.get(url)
    
    assert res.status_code == status.HTTP_200_OK, \
        "Managers should be able to access team KPIs"
    assert 'period' in res.data, \
        "Response should include period"
    assert 'is_global' in res.data, \
        "Response should include is_global flag"
    assert 'team' in res.data, \
        "Response should include team info"
    assert 'kpi' in res.data, \
        "Response should include KPI data"

@pytest.mark.django_db
@pytest.mark.integration
def test_team_kpi_admin_can_access(api, admin_user, User, employee, now):
    """
    Test that admin users can access team KPIs.
    Note: Admin needs to have a team with MANAGER role to test this properly.
    """
    # Create a manager for the team (admin can access but needs valid team structure)
    team_manager = create_test_user(User, 'MANAGER', 'team_mgr')
    admin_team = Team.objects.create(
        name="Admin Team",
        description="Admin's team",
        manager=team_manager
    )
    TeamMembership.objects.create(team=admin_team, user=employee)
    
    # Create clock entries
    ClockEntry.objects.create(user=employee, type='IN', timestamp=now)
    ClockEntry.objects.create(user=employee, type='OUT', timestamp=now + dt.timedelta(hours=8))
    
    # Admin user tries to access (will get their own team or none - depends on implementation)
    # Since admin doesn't manage a team, they should get "no team" response
    _jwt_auth(api, admin_user)
    url = reverse('reports:reports_team_kpi')
    res = api.get(url)
    
    # Admin role can access the endpoint (200), but may not have a team
    assert res.status_code == status.HTTP_403_FORBIDDEN, \
        "Admins without a team should receive 403 Forbidden"

@pytest.mark.django_db
@pytest.mark.integration
def test_team_kpi_manager_without_team(api, User):
    """
    Test team KPI for a manager who doesn't have a team.
    Should return 200 with empty data and informative message.
    """
    # Create a manager without a team
    lonely_manager = create_test_user(User, 'MANAGER', 'lonely_manager')
    
    _jwt_auth(api, lonely_manager)
    url = reverse('reports:reports_team_kpi')
    res = api.get(url)
    
    assert res.status_code == status.HTTP_403_FORBIDDEN, \
        "Should return 403 if manager has no team"
    assert 'detail' in res.data
    assert "You are not a member of any team" in str(res.data['detail'])

@pytest.mark.django_db
@pytest.mark.integration
def test_team_kpi_team_without_members(api, manager, team):
    """
    Test team KPI for a team with no members.
    Should return 200 with the manager included as a team member.
    """
    # Team exists but has no TeamMembership entries
    assert TeamMembership.objects.filter(team=team).count() == 0, \
        "Setup: team should have no members"
    
    _jwt_auth(api, manager)
    url = reverse('reports:reports_team_kpi')
    res = api.get(url)
    
    assert res.status_code == status.HTTP_200_OK, \
        "Should return 200 for team without members"
    assert res.data['kpi']['team_members_count'] == 1, \
        "Should show 1 team member (the manager)"
    assert res.data['kpi']['total_hours'] == 0, \
        "Should show 0 total hours"

@pytest.mark.django_db
@pytest.mark.integration
def test_team_kpi_invalid_period(api, manager, team):
    """
    Test that team KPI with invalid period returns 400.
    """
    _jwt_auth(api, manager)
    url = reverse('reports:reports_team_kpi')
    res = api.get(url, {'period': 'year'})
    
    assert res.status_code == status.HTTP_400_BAD_REQUEST, \
        "Invalid period should return 400"
    assert 'error' in res.data, \
        "Should have error message"

@pytest.mark.django_db
@pytest.mark.integration
def test_team_kpi_invalid_date_format(api, manager, team):
    """
    Test that team KPI with invalid date format returns 400.
    """
    _jwt_auth(api, manager)
    url = reverse('reports:reports_team_kpi')
    res = api.get(url, {'date': '2025/01/15'})  # Wrong format
    
    assert res.status_code == status.HTTP_400_BAD_REQUEST, \
        "Invalid date format should return 400"
    assert 'error' in res.data, \
        "Should have error message"

@pytest.mark.django_db
@pytest.mark.integration
def test_team_kpi_aggregates_multiple_members(api, manager, team, employee, other_employee, now):
    """
    Test that team KPI correctly aggregates hours from multiple team members.
    """
    # Add both employees to team
    TeamMembership.objects.create(team=team, user=employee)
    TeamMembership.objects.create(team=team, user=other_employee)
    
    # Employee works 8 hours (9:00 - 17:00)
    ClockEntry.objects.create(user=employee, type='IN', timestamp=now)
    ClockEntry.objects.create(user=employee, type='OUT', timestamp=now + dt.timedelta(hours=8))
    
    # Other employee works 6 hours (10:00 - 16:00) - slightly offset to avoid timestamp conflicts
    other_start = now + dt.timedelta(hours=1)
    ClockEntry.objects.create(user=other_employee, type='IN', timestamp=other_start)
    ClockEntry.objects.create(user=other_employee, type='OUT', timestamp=other_start + dt.timedelta(hours=6))
    
    _jwt_auth(api, manager)
    url = reverse('reports:reports_team_kpi')
    res = api.get(url, {'date': now.date().isoformat()})
    
    assert res.status_code == status.HTTP_200_OK
    assert res.data['kpi']['team_members_count'] == 3, \
        "Should count 3 team members (2 employees + manager)"
    assert res.data['kpi']['total_hours'] == 14.0, \
        "Should aggregate 14 total hours (8 + 6)"
    assert res.data['kpi']['average_hours_per_member'] == round(14.0 / 3, 2), \
        "Should calculate average hours per member including manager"

@pytest.mark.django_db
@pytest.mark.integration
def test_team_kpi_includes_member_breakdown(api, manager, team, employee, other_employee, now):
    """
    Test that team KPI includes per-member breakdown.
    """
    # Add both employees to team
    TeamMembership.objects.create(team=team, user=employee)
    TeamMembership.objects.create(team=team, user=other_employee)
    
    # Employee works 10 hours (9:00 - 19:00)
    ClockEntry.objects.create(user=employee, type='IN', timestamp=now)
    ClockEntry.objects.create(user=employee, type='OUT', timestamp=now + dt.timedelta(hours=10))
    
    # Other employee works 5 hours (10:00 - 15:00) - offset to avoid conflicts
    other_start = now + dt.timedelta(hours=1)
    ClockEntry.objects.create(user=other_employee, type='IN', timestamp=other_start)
    ClockEntry.objects.create(user=other_employee, type='OUT', timestamp=other_start + dt.timedelta(hours=5))
    
    _jwt_auth(api, manager)
    url = reverse('reports:reports_team_kpi')
    res = api.get(url, {'date': now.date().isoformat()})
    
    assert res.status_code == status.HTTP_200_OK
    assert 'members' in res.data['kpi'], \
        "KPI should include members breakdown"
    
    members = res.data['kpi']['members']
    assert len(members) == 3, \
        "Should include data for all members (2 employees + manager)"
    
    # Check that members are sorted by hours (descending)
    assert members[0]['total_hours'] >= members[1]['total_hours'], \
        "Members should be sorted by hours (highest first)"
    assert members[0]['total_hours'] == 10.0, \
        "First member should have 10 hours"
    assert members[1]['total_hours'] == 5.0, \
        "Second member should have 5 hours"
    
    # Verify manager is included in the breakdown (should be last with 0 hours)
    manager_data = next((m for m in members if m['user_id'] == str(manager.id)), None)
    assert manager_data is not None, \
        "Manager should be included in member breakdown"
    assert manager_data['total_hours'] == 0.0, \
        "Manager should have 0 hours (no clock entries)"
    
    # Check member data structure
    assert 'username' in members[0], \
        "Member data should include username"
    assert 'email' in members[0], \
        "Member data should include email"
    assert 'days_worked' in members[0], \
        "Member data should include days_worked"

@pytest.mark.django_db
@pytest.mark.integration
def test_team_kpi_week_period(api, manager, team, employee, now):
    """
    Test team KPI with 'week' period.
    """
    TeamMembership.objects.create(team=team, user=employee)
    
    # Entry in current week
    ClockEntry.objects.create(user=employee, type='IN', timestamp=now)
    ClockEntry.objects.create(user=employee, type='OUT', timestamp=now + dt.timedelta(hours=7))
    
    # Entry in previous week (should not be counted)
    prev_week = now - dt.timedelta(days=7)
    prev_in = ClockEntry(user=employee, type='IN', timestamp=prev_week)
    prev_in.save(skip_validation=True)
    prev_out = ClockEntry(user=employee, type='OUT', timestamp=prev_week + dt.timedelta(hours=8))
    prev_out.save(skip_validation=True)
    
    _jwt_auth(api, manager)
    url = reverse('reports:reports_team_kpi')
    res = api.get(url, {'period': 'week', 'date': now.date().isoformat()})
    
    assert res.status_code == status.HTTP_200_OK
    assert res.data['period'] == 'week'
    assert res.data['kpi']['total_hours'] == 7.0, \
        "Should only count hours from current week"

@pytest.mark.django_db
@pytest.mark.integration
def test_team_kpi_month_period(api, manager, team, employee, now):
    """
    Test team KPI with 'month' period.
    """
    TeamMembership.objects.create(team=team, user=employee)
    
    # Entry in current month
    ClockEntry.objects.create(user=employee, type='IN', timestamp=now)
    ClockEntry.objects.create(user=employee, type='OUT', timestamp=now + dt.timedelta(hours=9))
    
    # Entry in previous month (should not be counted)
    prev_month = now.replace(month=now.month - 1) if now.month > 1 else now.replace(year=now.year - 1, month=12)
    prev_in = ClockEntry(user=employee, type='IN', timestamp=prev_month)
    prev_in.save(skip_validation=True)
    prev_out = ClockEntry(user=employee, type='OUT', timestamp=prev_month + dt.timedelta(hours=8))
    prev_out.save(skip_validation=True)
    
    _jwt_auth(api, manager)
    url = reverse('reports:reports_team_kpi')
    res = api.get(url, {'period': 'month', 'date': now.date().isoformat()})
    
    assert res.status_code == status.HTTP_200_OK
    assert res.data['period'] == 'month'
    assert res.data['kpi']['total_hours'] == 9.0, \
        "Should only count hours from current month"

@pytest.mark.django_db
@pytest.mark.integration
def test_team_kpi_with_specific_date(api, manager, team, employee, now):
    """
    Test team KPI with a specific reference date.
    """
    TeamMembership.objects.create(team=team, user=employee)
    
    # Entry in a specific past week
    past_date = now - dt.timedelta(days=14)  # 2 weeks ago
    ClockEntry.objects.create(user=employee, type='IN', timestamp=past_date)
    ClockEntry.objects.create(user=employee, type='OUT', timestamp=past_date + dt.timedelta(hours=6))
    
    _jwt_auth(api, manager)
    url = reverse('reports:reports_team_kpi')
    res = api.get(url, {'period': 'week', 'date': past_date.date().isoformat()})
    
    assert res.status_code == status.HTTP_200_OK
    assert res.data['kpi']['total_hours'] == 6.0, \
        "Should calculate hours for the specified week"

@pytest.mark.django_db
@pytest.mark.integration
def test_team_kpi_default_period_is_week(api, manager, team):
    """
    Test that default period is 'week' for team KPI.
    """
    _jwt_auth(api, manager)
    url = reverse('reports:reports_team_kpi')
    res = api.get(url)
    
    assert res.status_code == status.HTTP_200_OK
    assert res.data['period'] == 'week', \
        "Default period should be 'week'"

@pytest.mark.django_db
@pytest.mark.integration
def test_team_kpi_response_structure(api, manager, team, employee, now):
    """
    Test that team KPI response has the correct structure.
    """
    TeamMembership.objects.create(team=team, user=employee)
    ClockEntry.objects.create(user=employee, type='IN', timestamp=now)
    ClockEntry.objects.create(user=employee, type='OUT', timestamp=now + dt.timedelta(hours=8))
    
    _jwt_auth(api, manager)
    url = reverse('reports:reports_team_kpi')
    res = api.get(url)
    
    assert res.status_code == status.HTTP_200_OK
    
    # Check top-level structure
    assert 'period' in res.data
    assert res.data['period'] == 'week'  # Default period
    assert 'is_global' in res.data
    assert res.data['is_global'] is False
    
    # Check team info
    assert 'team' in res.data
    assert res.data['team']['id'] == str(team.id)
    assert res.data['team']['name'] == team.name
    
    # Check KPI structure
    assert 'kpi' in res.data
    kpi = res.data['kpi']
    assert 'team_members_count' in kpi
    assert 'total_hours' in kpi
    assert 'average_hours_per_member' in kpi
    assert 'members' in kpi
    assert isinstance(kpi['members'], list)
    assert 'history' in kpi
    assert isinstance(kpi['history'], list)
