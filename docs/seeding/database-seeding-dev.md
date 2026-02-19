# Database Seeding Guide - Development Environment

This guide provides information about the automated development seeding process used to populate the Time Manager database.

**⚠️ WARNING: This is for DEVELOPMENT ONLY.**

## Overview

The development seed (`./scripts/seed/seed-database.sh dev`) creates a rich dataset with **26 users** spread across **5 thematic teams**.

It is designed to test various KPI scenarios:
- **Workaholics** (High hours, weekend work)
- **Late Arrivals** (High lateness rate)
- **Forgetful Users** (Missing clock-outs for anomaly testing)
- **Perfect Employees** (Baseline for stats)

## 🔑 Quick Access Credentials

For a complete list of all 26 generated accounts, please refer to:
👉 **[DEV_DATA_CREDENTIALS.md](./DEV_DATA_CREDENTIALS.md)**

### Shortcut Summary
- **Admin**: `dev-admin` / `dev123`
- **Managers**: `manager123`
- **Employees**: `user123`

## Generated Teams & Scenarios

### 1. Avengers Initiative (R&D)
- **Concept**: High performance, mixed profiles.
- **Key Profiles**: 
  - Tony Stark (Workaholic Manager)
  - Bruce Banner (Forgetful - Creates anomalies)

### 2. Hogwarts School (Legacy Code)
- **Concept**: The "Late" Team. Useful for testing Lateness Gauge.
- **Key Profiles**:
  - Ron Weasley (Always late)
  - Neville Longbottom (Forgetful)

### 3. Jedi Council (Ops)
- **Concept**: Burnout & Chaos.
- **Key Profiles**:
  - Anakin Skywalker (Excessive hours)
  - Jar-Jar Binks (Random patterns)

### 4. The Fellowship (QA)
- **Concept**: Reliability.
- **Key Profiles**:
  - Frodo & Sam (Perfect/Consistent attendance)

### 5. Wayne Enterprises (Finance)
- **Concept**: Night shifts & Irregular hours.
- **Key Profiles**:
  - Bruce Wayne (Night shift work)
  - Selina Kyle (Unpredictable)

## How to Run

```bash
# From project root
./scripts/seed/seed-database.sh dev
```

This command will:
1. **Wipe** the current database.
2. **Create** the Admin, Managers, and Employees.
3. **Generate** 6 months of historical clock entries based on the specific psychological profile of each character.```

```bash
echo "
from user.models import User
from team_manager.models import Team, TeamMembership

# Team assignments mapping
team_assignments = {
    'Frontend Development': ['Emma Davis', 'Tom Brown'],
    'Backend Engineering': ['Tom Brown', 'James Miller'],
    'Quality Assurance': ['James Miller', 'Sophia Taylor'],
    'Product Design': ['Emma Davis', 'Olivia Thomas'],
    'Customer Success': ['Daniel Anderson', 'Olivia Thomas'],
}

for team_name, employee_names in team_assignments.items():
    team = Team.objects.get(name=team_name)
    for employee_name in employee_names:
        first_name, last_name = employee_name.split(' ')
        try:
            employee = User.objects.get(first_name=first_name, last_name=last_name)
            membership, created = TeamMembership.objects.get_or_create(team=team, user=employee)
            if created:
                print(f'✅ Added {employee_name} to {team_name}')
            else:
                print(f'⚠️ {employee_name} already in {team_name}')
        except User.DoesNotExist:
            print(f'❌ User {employee_name} not found')

print(f'📊 Total team memberships: {TeamMembership.objects.count()}')
" | docker-compose exec -T backend python manage.py shell
```

## 6. Create Clock Entries

```bash
echo "
from user.models import User
from time_clock.models import ClockEntry
import random

# Get all employees for clock entries
employees = User.objects.filter(role='EMPLOYEE')

# Clock entry notes
notes_in = ['Morning start', 'Ready to work', 'Starting the day', 'Good morning!', 'Back from lunch', 'Afternoon session']
notes_out = ['End of day', 'Heading home', 'Done for today', 'See you tomorrow!', 'Lunch break', 'Quick break']

entries_created = 0

# Create varied clock entries for each employee
for user in employees:
    # Create 8-12 clock entries per employee with varied patterns
    num_entries = random.randint(8, 12)
    
    for i in range(num_entries):
        # Alternate between IN and OUT, starting with IN
        entry_type = 'IN' if i % 2 == 0 else 'OUT'
        note_list = notes_in if entry_type == 'IN' else notes_out
        
        try:
            ClockEntry.objects.create(
                user=user,
                type=entry_type,
                note=random.choice(note_list)
            )
            entries_created += 1
        except Exception as e:
            print(f'⚠️ Error creating entry for {user.first_name}: {e}')
            break  # Stop if validation fails (e.g., duplicate state)

print(f'✅ Created {entries_created} clock entries')
print(f'📊 Total clock entries: {ClockEntry.objects.count()}')
" | docker-compose exec -T backend python manage.py shell
```

## 7. Verify Database Population

```bash
echo "
from user.models import User
from team_manager.models import Team, TeamMembership
from time_clock.models import ClockEntry

print('🎯 Database Population Summary')
print('=' * 40)
print(f'👥 Users: {User.objects.count()}')
print(f'   - Managers: {User.objects.filter(role=\"MANAGER\").count()}')
print(f'   - Employees: {User.objects.filter(role=\"EMPLOYEE\").count()}')
print(f'🏢 Teams: {Team.objects.count()}')
print(f'🤝 Team Memberships: {TeamMembership.objects.count()}')
print(f'⏰ Clock Entries: {ClockEntry.objects.count()}')

print('\\n👥 Users by Role:')
for user in User.objects.all().order_by('role', 'first_name'):
    print(f'  {user.role:8} | {user.first_name} {user.last_name:15} | {user.email}')

print('\\n🏢 Teams Overview:')
for team in Team.objects.all():
    member_count = team.memberships.count()
    print(f'  {team.name:20} | Manager: {team.manager.first_name} {team.manager.last_name:15} | Members: {member_count}')

print('\\n✅ Database successfully populated!')
" | docker-compose exec -T backend python manage.py shell
```

## Reset Database (If Needed)

To start fresh:

```bash
# Stop containers
docker-compose down

# Remove database volume
docker volume rm t-dev-700-project-nce_15_postgres_data

# Start containers
docker-compose up -d

# Run migrations
docker-compose exec backend python manage.py migrate

# Run seeding commands above
```

## Access Information

After seeding:

- **Django Admin**: `http://localhost/admin/`
- **Superuser**: `dev-admin` / `dev123`
- **Manager Password**: `manager123`
- **Employee Password**: `user123`

## Notes

- All timestamps use `auto_now_add=True`, so they're automatically set to current time
- Clock entries follow validation rules (can't clock IN if already IN, etc.)
- Team memberships prevent duplicates with `unique_together` constraint
- Users have realistic email addresses and phone numbers
- Teams have logical member assignments based on roles