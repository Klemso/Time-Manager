#!/bin/bash

# Time Manager Database Seeding Tool
# This script provides quick commands for populating the database with different data sets:
# - Development: Fictional characters (Marvel, Harry Potter, Game of Thrones, Tech Legends)
# - Production: Professional business structure (3 teams, 19 realistic users)
# - Historical Data: 6 months of realistic work patterns and clock entries

set -e  # Exit on any error

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"

echo "Time Manager Database Seeding Tools"
echo "======================================"

# Function to show usage
show_usage() {
    echo "Usage: $0 [dev|prod|reset|status|clock|help]"
    echo ""
    echo "Commands:"
    echo "  dev       - Seed database with fictional characters (Marvel, Harry Potter, etc.)"
    echo "  prod      - Seed database with professional business structure (3 teams, 19 users)" 
    echo "  clock     - Generate historical clock entries for existing users (6 months)"
    echo "  reset     - Reset database (WARNING: deletes all data)"
    echo "  status    - Show current database status"
    echo "  help      - Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 dev      # Load fictional characters + clock entries"
    echo "  $0 prod     # Load professional business data + clock entries"
    echo "  $0 clock    # Generate clock entries only (requires existing users)"
    echo "  $0 status   # Check what's currently in the database"
    echo ""
    echo "Data Differences:"
    echo "  Development: Tony Stark, Harry Potter, @dev-timemanager.local + 6 months of clock data"
    echo "  Production:  Robert Chen, Maria Rodriguez, @yourcompany.com + 6 months of clock data"
}

# Determine execution mode (docker or local)
EXEC_MODE="docker"
if [[ "$SCRIPT_DIR" == *"frontend"* ]]; then
    EXEC_MODE="local"
fi

# Check if running in local mode (USE_SQLITE=true in .env)
if [[ -f "$PROJECT_ROOT/.env" ]]; then
    if grep -q "USE_SQLITE=true" "$PROJECT_ROOT/.env"; then
        EXEC_MODE="local"
        echo "SQLite mode detected - running in local mode"
    fi
fi

# Function to execute Django commands based on mode
django_exec() {
    if [[ "$EXEC_MODE" == "docker" ]]; then
        docker-compose exec -T backend python manage.py "$@"
    else
        cd "$PROJECT_ROOT/backend"
        python manage.py "$@"
    fi
}

# Function to check if docker-compose is running
check_docker() {
    if [[ "$EXEC_MODE" == "docker" ]]; then
        if ! docker-compose ps | grep -q "Up"; then
            echo "❌ Docker containers are not running!"
            echo "   Start them with: docker-compose up -d"
            exit 1
        fi
    fi
}

# Function to show database status
show_status() {
    echo "Current Database Status:"
    echo "=========================="
    
    django_exec shell << 'EOF'
from user.models import User
from team_manager.models import Team, TeamMembership
from time_clock.models import ClockEntry

print(f"Users: {User.objects.count()}")
print(f"   - Superusers: {User.objects.filter(is_superuser=True).count()}")
print(f"   - Managers: {User.objects.filter(role='MANAGER').count()}")  
print(f"   - Employees: {User.objects.filter(role='EMPLOYEE').count()}")
print(f"Teams: {Team.objects.count()}")
print(f"Team Memberships: {TeamMembership.objects.count()}")
print(f"Clock Entries: {ClockEntry.objects.count()}")

if User.objects.count() > 0:
    print("\nUsers Overview:")
    for user in User.objects.all().order_by('-is_superuser', 'role', 'first_name'):
        user_type = 'SUPERUSER' if user.is_superuser else user.role
        print(f"  {user_type:10} | {user.first_name} {user.last_name:20} | {user.email}")
EOF
}

# Function to seed clock entries with historical data
seed_clock_entries() {
    echo "🕒 Creating historical clock entries..."
    echo "Generating realistic work patterns for the last 6 months..."
    
    django_exec shell << 'EOF'
import random
from datetime import datetime, timedelta
from django.utils import timezone
from user.models import User
from time_clock.models import ClockEntry

# Definition des profils de pointage
PROFILES = {
    # 1. Avengers (Tech/Workaholic)
    'tony.stark': {'type': 'WORKAHOLIC', 'late_chance': 0.1, 'miss_out_chance': 0.0},
    'steve.rogers': {'type': 'PERFECT', 'late_chance': 0.0, 'miss_out_chance': 0.0},
    'natasha.romanoff': {'type': 'PERFECT', 'late_chance': 0.01, 'miss_out_chance': 0.0},
    'bruce.banner': {'type': 'FORGETFUL', 'late_chance': 0.05, 'miss_out_chance': 0.3},
    'peter.parker': {'type': 'NORMAL', 'late_chance': 0.2, 'miss_out_chance': 0.05},

    # 2. Hogwarts (Magic/Late)
    'hermione.granger': {'type': 'PERFECT', 'late_chance': 0.0, 'miss_out_chance': 0.0},
    'harry.potter': {'type': 'NORMAL', 'late_chance': 0.15, 'miss_out_chance': 0.0},
    'ron.weasley': {'type': 'LATE', 'late_chance': 0.8, 'miss_out_chance': 0.05},
    'neville.longbottom': {'type': 'FORGETFUL', 'late_chance': 0.1, 'miss_out_chance': 0.25},
    'draco.malfoy': {'type': 'LATE', 'late_chance': 0.5, 'miss_out_chance': 0.1},

    # 3. Jedi Council (Ops/Burnout)
    'yoda': {'type': 'PERFECT', 'late_chance': 0.0, 'miss_out_chance': 0.0},
    'obiwan.kenobi': {'type': 'PERFECT', 'late_chance': 0.02, 'miss_out_chance': 0.0},
    'anakin.skywalker': {'type': 'WORKAHOLIC', 'late_chance': 0.1, 'miss_out_chance': 0.1}, # Emotional
    'ahsoka.tano': {'type': 'NORMAL', 'late_chance': 0.05, 'miss_out_chance': 0.0},
    'jarjar.binks': {'type': 'FORGETFUL', 'late_chance': 0.4, 'miss_out_chance': 0.4}, # Chaos

    # 4. Fellowship (QA/Reliable)
    'gandalf': {'type': 'NORMAL', 'late_chance': 0.4, 'miss_out_chance': 0.0}, # Precisely when he means to
    'frodo.baggins': {'type': 'PERFECT', 'late_chance': 0.05, 'miss_out_chance': 0.0},
    'samwise.gamgee': {'type': 'WORKAHOLIC', 'late_chance': 0.0, 'miss_out_chance': 0.0},
    'peregrin.took': {'type': 'LATE', 'late_chance': 0.6, 'miss_out_chance': 0.05}, # Snacks
    'aragorn': {'type': 'NORMAL', 'late_chance': 0.05, 'miss_out_chance': 0.0},

    # 5. Bat Family (Finance/Night)
    'bruce.wayne': {'type': 'WORKAHOLIC', 'late_chance': 0.2, 'miss_out_chance': 0.0},
    'dick.grayson': {'type': 'NORMAL', 'late_chance': 0.1, 'miss_out_chance': 0.0},
    'barbara.gordon': {'type': 'PERFECT', 'late_chance': 0.0, 'miss_out_chance': 0.0},
    'selina.kyle': {'type': 'LATE', 'late_chance': 0.7, 'miss_out_chance': 0.2},
    'alfred.pennyworth': {'type': 'PERFECT', 'late_chance': 0.0, 'miss_out_chance': 0.0},

    # Free Agents
    'wade.wilson': {'type': 'FORGETFUL', 'late_chance': 0.9, 'miss_out_chance': 0.9}, # Chaos
}

def generate_work_day(user, date, profile):
    """Generate clock entries based on user profile."""
    entries = []
    
    # --- 1. DETERMINE START TIME ---
    base_hour = 9
    minute_offset = 0
    
    if profile['type'] == 'LATE' or (random.random() < profile.get('late_chance', 0.1)):
        # Retardataires ou pas de chance : Arrivée entre 9h30 et 10h30
        base_hour = 9
        minute_offset = random.randint(30, 90)
    elif profile['type'] == 'WORKAHOLIC':
        # Workaholic : Arrive tôt (7h30 - 8h30)
        base_hour = 7
        minute_offset = random.randint(30, 90)
    elif profile['type'] == 'PERFECT':
        # Parfait : 8h55 - 9h00
        base_hour = 8
        minute_offset = random.randint(55, 60)
    else:
        # Normal : 8h50 - 9h10
        base_hour = 8
        minute_offset = random.randint(50, 70) // 10 * 10 # Arrondi

    clock_in_time = date.replace(hour=base_hour, minute=0) + timedelta(minutes=minute_offset)
    
    entries.append(ClockEntry(
        user=user,
        type='IN',
        timestamp=clock_in_time,
        note="Morning arrival"
    ))
    
    # --- 2. LUNCH BREAK (Most people take it) ---
    if random.random() > 0.1: # 90% take lunch
        lunch_start_hour = 12
        lunch_start_min = random.randint(0, 45)
        lunch_out = date.replace(hour=lunch_start_hour, minute=lunch_start_min)
        
        # Ensure lunch starts after arrival provided arrival was early enough
        if lunch_out > clock_in_time + timedelta(hours=1):
            entries.append(ClockEntry(user=user, type='OUT', timestamp=lunch_out, note="Lunch"))
            
            # Lunch duration: 45m to 90m
            lunch_duration = random.randint(45, 90)
            lunch_in = lunch_out + timedelta(minutes=lunch_duration)
            entries.append(ClockEntry(user=user, type='IN', timestamp=lunch_in, note="Back from lunch"))

    # --- 3. DETERMINE END TIME ---
    end_hour = 17
    end_minute = 0
    
    if profile['type'] == 'WORKAHOLIC':
        # Late finish: 19h00 - 22h00
        end_hour = random.randint(19, 21)
        end_minute = random.randint(0, 59)
    elif profile['type'] == 'LATE':
         # Compensates? Sometimes. 18h00 - 19h00
        end_hour = 18
        end_minute = random.randint(0, 45)
    elif profile['type'] == 'PERFECT':
        # 18h00 pile
        end_hour = 18
        end_minute = random.randint(0, 5)
    else:
        # Normal: 17h45 - 18h15
        end_hour = 17
        end_minute = random.randint(45, 75) // 5 * 5

    clock_out_time = date.replace(hour=end_hour, minute=0) + timedelta(minutes=end_minute)
    
    # Ensure end time is consistent
    last_action_time = entries[-1].timestamp
    if clock_out_time < last_action_time + timedelta(hours=1):
         clock_out_time = last_action_time + timedelta(hours=2)

    # --- 4. APPLY "FORGET TO CLOCK OUT" ---
    # If forgetful, we just DON'T add the last entry
    should_clock_out = True
    if profile['type'] == 'FORGETFUL' and random.random() < profile.get('miss_out_chance', 0.3):
        should_clock_out = False
        
    if should_clock_out:
        entries.append(ClockEntry(
            user=user,
            type='OUT',
            timestamp=clock_out_time,
            note="End of day"
        ))
    
    return entries

# Clear existing clock entries first
existing_count = ClockEntry.objects.count()
if existing_count > 0:
    ClockEntry.objects.all().delete()
    print(f"🗑️  Cleared {existing_count} existing clock entries")

# Get all active users
users = User.objects.filter(is_active=True)
if not users.exists():
    print("❌ No users found! Please seed users first.")
    exit()

print(f"📝 Creating clock entries for {users.count()} users...")

entries_created = 0
today = timezone.now().date() - timedelta(days=1)
days_back = 180  # 6 months of historical data

for user in users:
    # Determine profile
    profile = PROFILES.get(user.username, {'type': 'NORMAL', 'late_chance': 0.15})
    print(f"   Generating for {user.first_name} ({profile['type']})...")
    
    # Generate all dates first
    work_dates = []
    for i in range(days_back):
        current_date = today - timedelta(days=i)
        
        # Skip weekends
        if current_date.weekday() >= 5: continue
        
        # Workaholic works sometimes on saturday
        if profile['type'] == 'WORKAHOLIC' and current_date.weekday() == 5 and random.random() < 0.3:
             work_dates.append(current_date)
             continue

        # Skip random days (vacation/sick) - Less likely for workaholic
        skip_chance = 0.05 if profile['type'] == 'WORKAHOLIC' else 0.1
        if random.random() < skip_chance: continue
            
        work_dates.append(current_date)
    
    work_dates.sort()
    
    user_entries = []
    for current_date in work_dates:
        work_date = timezone.make_aware(datetime.combine(current_date, datetime.min.time()))
        try:
            day_entries = generate_work_day(user, work_date, profile)
            user_entries.extend(day_entries)
        except Exception as e:
            continue
    
    ClockEntry.objects.bulk_create(user_entries, ignore_conflicts=True)
    entries_created += len(user_entries)

print(f"Created {entries_created} clock entries successfully!")
EOF
}

# Function to reset database
reset_database() {
    echo "WARNING: This will DELETE ALL DATA in the database!"
    echo "Are you sure you want to continue? (type 'YES' to confirm)"
    read -r confirmation
    
    if [[ "$confirmation" != "YES" ]]; then
        echo "Reset cancelled."
        exit 0
    fi
    
    echo "Resetting database..."
    docker-compose down
    docker volume rm timemanager_dev_postgres_data 2>/dev/null || true
    docker-compose up -d
    
    # Wait for database to be ready
    echo "Waiting for database to be ready..."
    sleep 10
    
    echo "Running migrations..."
    if [[ "$EXEC_MODE" == "docker" ]]; then
        docker-compose exec backend python manage.py migrate
    else
        cd "$PROJECT_ROOT/backend"
        python manage.py migrate
    fi
    
    echo "Database reset complete!"
}

# Function to seed development data
seed_development() {
    echo "Loading EXTENDED fictional development data..."
    echo "Creating 5 Teams, 1 Admin, 5 Managers, 20 Employees (26 Users total)"
    echo ""
    
    # --- 1. SUPERUSER ---
    echo "Creating development superuser..."
    django_exec shell << 'EOF'
from user.models import User
try:
    if not User.objects.filter(username='dev-admin').exists():
        user = User.objects.create_superuser('dev-admin', 'admin@dev-timemanager.local', 'dev123', first_name='Nick', last_name='Fury', phone='0000000000', role='MANAGER')
        print(f'✅ Dev Superuser created: {user}')
    else:
        print('ℹ️  Dev Superuser already exists')
except Exception as e:
    print(f'⚠️ Error creating superuser: {e}')
EOF

    # --- 2. TEAMS & MEMBERS ---
    echo "Creating Teams and Members..."
    django_exec shell << 'EOF'
from user.models import User
from team_manager.models import Team, TeamMembership

# Data Structure: Team Name -> { Manager, Employees }
ROSTER = {
    # TEAM 1: TECH (Workaholic / Perfect mix)
    'Avengers Initiative': {
        'desc': 'R&D and Planetary Defense',
        'manager': {'username': 'tony.stark', 'first': 'Tony', 'last': 'Stark', 'email': 'tony.stark@dev-timemanager.local'},
        'members': [
            {'username': 'steve.rogers', 'first': 'Steve', 'last': 'Rogers', 'email': 'steve.rogers@dev-timemanager.local'},     # Perfect
            {'username': 'natasha.romanoff', 'first': 'Natasha', 'last': 'Romanoff', 'email': 'natasha.romanoff@dev-timemanager.local'}, # Perfect
            {'username': 'bruce.banner', 'first': 'Bruce', 'last': 'Banner', 'email': 'bruce.banner@dev-timemanager.local'},    # Forgetful/Distracted
            {'username': 'peter.parker', 'first': 'Peter', 'last': 'Parker', 'email': 'peter.parker@dev-timemanager.local'}   # Normal/Late
        ]
    },
    # TEAM 2: BACKEND (Magic / Late)
    'Hogwarts School': {
        'desc': 'Magic & Legacy Code Maintenance',
        'manager': {'username': 'hermione.granger', 'first': 'Hermione', 'last': 'Granger', 'email': 'hermione.granger@dev-timemanager.local'},
        'members': [
            {'username': 'harry.potter', 'first': 'Harry', 'last': 'Potter', 'email': 'harry.potter@dev-timemanager.local'},   # Normal
            {'username': 'ron.weasley', 'first': 'Ron', 'last': 'Weasley', 'email': 'ron.weasley@dev-timemanager.local'},       # Late
            {'username': 'neville.longbottom', 'first': 'Neville', 'last': 'Longbottom', 'email': 'neville.longbottom@dev-timemanager.local'}, # Forgetful
            {'username': 'draco.malfoy', 'first': 'Draco', 'last': 'Malfoy', 'email': 'draco.malfoy@dev-timemanager.local'}    # Dissipated/Leaves early
        ]
    },
    # TEAM 3: OPS (Wisdom / Burnout)
    'Jedi Council': {
        'desc': 'System Operations & Balance',
        'manager': {'username': 'yoda', 'first': 'Master', 'last': 'Yoda', 'email': 'master.yoda@dev-timemanager.local'},
        'members': [
            {'username': 'obiwan.kenobi', 'first': 'Obi-Wan', 'last': 'Kenobi', 'email': 'obiwan.kenobi@dev-timemanager.local'},     # Perfect
            {'username': 'anakin.skywalker', 'first': 'Anakin', 'last': 'Skywalker', 'email': 'anakin.skywalker@dev-timemanager.local'}, # Workaholic
            {'username': 'ahsoka.tano', 'first': 'Ahsoka', 'last': 'Tano', 'email': 'ahsoka.tano@dev-timemanager.local'},         # Normal
            {'username': 'jarjar.binks', 'first': 'Jar-Jar', 'last': 'Binks', 'email': 'jarjar.binks@dev-timemanager.local'}         # Chaos/Late
        ]
    },
    # TEAM 4: QA (Long Journey / Reliable)
    'The Fellowship': {
        'desc': 'Quality Assurance & Ring Delivery',
        'manager': {'username': 'gandalf', 'first': 'Gandalf', 'last': 'The Grey', 'email': 'gandalf.thegrey@dev-timemanager.local'},
        'members': [
            {'username': 'frodo.baggins', 'first': 'Frodo', 'last': 'Baggins', 'email': 'frodo.baggins@dev-timemanager.local'},    # Reliable
            {'username': 'samwise.gamgee', 'first': 'Samwise', 'last': 'Gamgee', 'email': 'samwise.gamgee@dev-timemanager.local'},    # Workaholic/Dedicated
            {'username': 'peregrin.took', 'first': 'Peregrin', 'last': 'Took', 'email': 'peregrin.took@dev-timemanager.local'},   # Late/Snacks
            {'username': 'aragorn', 'first': 'Aragorn', 'last': 'Elessar', 'email': 'aragorn.elessar@dev-timemanager.local'}       # Normal
        ]
    },
    # TEAM 5: FINANCE/SECURITY (Night Shift)
    'Wayne Enterprises': {
        'desc': 'Finance, Tech & Vigilantism',
        'manager': {'username': 'bruce.wayne', 'first': 'Bruce', 'last': 'Wayne', 'email': 'bruce.wayne@dev-timemanager.local'},
        'members': [
            {'username': 'dick.grayson', 'first': 'Dick', 'last': 'Grayson', 'email': 'dick.grayson@dev-timemanager.local'},      # Normal
            {'username': 'barbara.gordon', 'first': 'Barbara', 'last': 'Gordon', 'email': 'barbara.gordon@dev-timemanager.local'}, # Perfect/Remote
            {'username': 'selina.kyle', 'first': 'Selina', 'last': 'Kyle', 'email': 'selina.kyle@dev-timemanager.local'},          # Late/Unpredictable
            {'username': 'alfred.pennyworth', 'first': 'Alfred', 'last': 'Pennyworth', 'email': 'alfred.pennyworth@dev-timemanager.local'} # Perfect/Early
        ]
    }
}

phone_counter = 1000

for team_name, data in ROSTER.items():
    # 1. Create Manager
    mgr_data = data['manager']
    phone_counter += 1
    try:
        manager, _ = User.objects.get_or_create(
            username=mgr_data['username'],
            defaults={
                'email': mgr_data['email'],
                'first_name': mgr_data['first'],
                'last_name': mgr_data['last'],
                'phone': f'5555-{phone_counter}',
                'role': 'MANAGER',
                'is_active': True
            }
        )
        if _: 
            manager.set_password('manager123')
            manager.save()
            print(f'👤 Manager created: {manager.first_name} {manager.last_name}')
    except Exception as e:
        print(f'⚠️ Error creating manager {mgr_data["username"]}: {e}')
        continue

    # 2. Create Team
    try:
        team, created = Team.objects.get_or_create(
            name=team_name,
            defaults={
                'description': data['desc'],
                'manager': manager
            }
        )
        if created:
            print(f'🏢 Team created: {team.name} (Mgr: {manager.first_name})')
        else:
            # Update manager if changed
            team.manager = manager
            team.save()
    except Exception as e:
         print(f'⚠️ Error creating team {team_name}: {e}')
         continue

    # 3. Create Employees & Assign to Team
    for mem_data in data['members']:
        phone_counter += 1
        try:
            employee, _ = User.objects.get_or_create(
                username=mem_data['username'],
                defaults={
                    'email': mem_data['email'],
                    'first_name': mem_data['first'],
                    'last_name': mem_data['last'],
                    'phone': f'5555-{phone_counter}',
                    'role': 'EMPLOYEE',
                    'is_active': True
                }
            )
            if _:
                employee.set_password('user123')
                employee.save()
            
            # Link to Team
            TeamMembership.objects.get_or_create(team=team, user=employee)
            print(f'   Build Team: added {employee.first_name} {employee.last_name}')
            
        except Exception as e:
            print(f'⚠️ Error processing member {mem_data["username"]}: {e}')

EOF

    echo "Creating Free Agent (for testing add member)..."
    django_exec shell << 'EOF'
from user.models import User
try:
    wade, _ = User.objects.get_or_create(
        username='wade.wilson',
        defaults={
            'email': 'wade.wilson@dev-timemanager.local', 
            'first_name': 'Wade', 
            'last_name': 'Wilson', 
            'phone': '5555-9999',
            'role': 'EMPLOYEE'
        }
    )
    if _:
        wade.set_password('user123')
        wade.save()
        print("👤 Free Agent Created: Wade Wilson")
except Exception as e:
    print(f"Error: {e}")
EOF

    echo ""
    echo "Development Seeding Complete!"
    echo "Stats:"
    echo "  - 5 Teams (Avengers, Hogwarts, Jedi, Fellowship, Wayne Ent.)"
    echo "  - 1 Admin (dev-admin)"
    echo "  - 5 Managers (tony.stark, hermione.granger, yoda, gandalf, bruce.wayne)"
    echo "  - 20 Employees (4 per team)"
    echo "  - 1 Free Agent (wade.wilson)"
    echo ""
    
    # Add clock entries for development data
    echo "🕒 Adding historical clock entries for development users..."
    seed_clock_entries
}

# Function to seed production data
seed_production() {
    echo "Loading professional production data..."
    echo "This includes realistic business structure with 3 teams of 5 people each."
    echo ""
    
    echo "IMPORTANT: Change all passwords immediately after deployment!"
    echo ""
    
    # Create production superuser
    echo "Creating production superuser..."
    django_exec shell << 'EOF'
from user.models import User
try:
    user = User.objects.create_superuser('admin', 'admin@yourcompany.com', 'CHANGE_THIS_PASSWORD_IMMEDIATELY', first_name='System', last_name='Administrator', phone='0000000001', role='MANAGER')
    print(f'Production superuser created: {user}')
except Exception as e:
    print(f'Superuser might already exist: {e}')
EOF

    echo "Creating team managers..."
    django_exec shell << 'EOF'
from user.models import User

# Create professional team managers
managers_data = [
    {'username': 'robert.chen', 'email': 'robert.chen@yourcompany.com', 'first_name': 'Robert', 'last_name': 'Chen', 'phone': '0000000002'},
    {'username': 'maria.rodriguez', 'email': 'maria.rodriguez@yourcompany.com', 'first_name': 'Maria', 'last_name': 'Rodriguez', 'phone': '0000000003'},
    {'username': 'david.thompson', 'email': 'david.thompson@yourcompany.com', 'first_name': 'David', 'last_name': 'Thompson', 'phone': '0000000004'},
]

for manager_data in managers_data:
    try:
        manager = User.objects.create_user(password='SecureManager2024!', role='MANAGER', **manager_data)
        print(f'Manager created: {manager.first_name} {manager.last_name} ({manager.email})')
    except Exception as e:
        print(f'Manager {manager_data["first_name"]} might already exist')
EOF

    echo "Creating Finance & Accounting team..."
    django_exec shell << 'EOF'
from user.models import User

# Finance Team - 5 employees
finance_employees = [
    {'username': 'jennifer.white', 'email': 'jennifer.white@yourcompany.com', 'first_name': 'Jennifer', 'last_name': 'White', 'phone': '0000000005'},
    {'username': 'michael.brown', 'email': 'michael.brown@yourcompany.com', 'first_name': 'Michael', 'last_name': 'Brown', 'phone': '0000000006'},
    {'username': 'sarah.johnson', 'email': 'sarah.johnson@yourcompany.com', 'first_name': 'Sarah', 'last_name': 'Johnson', 'phone': '0000000007'},
    {'username': 'james.wilson', 'email': 'james.wilson@yourcompany.com', 'first_name': 'James', 'last_name': 'Wilson', 'phone': '0000000008'},
    {'username': 'lisa.anderson', 'email': 'lisa.anderson@yourcompany.com', 'first_name': 'Lisa', 'last_name': 'Anderson', 'phone': '0000000009'},
]

for employee_data in finance_employees:
    try:
        employee = User.objects.create_user(password='SecureEmployee2024!', role='EMPLOYEE', **employee_data)
        print(f'Finance Employee: {employee.first_name} {employee.last_name}')
    except Exception as e:
        print(f'Finance employee {employee_data["first_name"]} might already exist')
EOF

    echo "Creating Engineering & Development team..."
    django_exec shell << 'EOF'
from user.models import User

# Engineering Team - 5 employees
engineering_employees = [
    {'username': 'alex.garcia', 'email': 'alex.garcia@yourcompany.com', 'first_name': 'Alex', 'last_name': 'Garcia', 'phone': '0000000010'},
    {'username': 'emily.davis', 'email': 'emily.davis@yourcompany.com', 'first_name': 'Emily', 'last_name': 'Davis', 'phone': '0000000011'},
    {'username': 'ryan.miller', 'email': 'ryan.miller@yourcompany.com', 'first_name': 'Ryan', 'last_name': 'Miller', 'phone': '0000000012'},
    {'username': 'sophia.martinez', 'email': 'sophia.martinez@yourcompany.com', 'first_name': 'Sophia', 'last_name': 'Martinez', 'phone': '0000000013'},
    {'username': 'daniel.taylor', 'email': 'daniel.taylor@yourcompany.com', 'first_name': 'Daniel', 'last_name': 'Taylor', 'phone': '0000000014'},
]

for employee_data in engineering_employees:
    try:
        employee = User.objects.create_user(password='SecureEmployee2024!', role='EMPLOYEE', **employee_data)
        print(f'Engineering Employee: {employee.first_name} {employee.last_name}')
    except Exception as e:
        print(f'Engineering employee {employee_data["first_name"]} might already exist')
EOF

    echo "Creating Operations & Support team..."
    django_exec shell << 'EOF'
from user.models import User

# Operations Team - 5 employees
operations_employees = [
    {'username': 'natalie.clark', 'email': 'natalie.clark@yourcompany.com', 'first_name': 'Natalie', 'last_name': 'Clark', 'phone': '0000000015'},
    {'username': 'christopher.lee', 'email': 'christopher.lee@yourcompany.com', 'first_name': 'Christopher', 'last_name': 'Lee', 'phone': '0000000016'},
    {'username': 'amanda.harris', 'email': 'amanda.harris@yourcompany.com', 'first_name': 'Amanda', 'last_name': 'Harris', 'phone': '0000000017'},
]

for employee_data in operations_employees:
    try:
        employee = User.objects.create_user(password='SecureEmployee2024!', role='EMPLOYEE', **employee_data)
        print(f'Operations Employee: {employee.first_name} {employee.last_name}')
    except Exception as e:
        print(f'Operations employee {employee_data["first_name"]} might already exist')
EOF

    echo "Creating professional teams..."
    django_exec shell << 'EOF'
from user.models import User
from team_manager.models import Team

try:
    # Get managers
    robert = User.objects.get(username='robert.chen')
    maria = User.objects.get(username='maria.rodriguez')
    david = User.objects.get(username='david.thompson')
    
    # Create professional teams
    teams_data = [
        {'name': 'Finance & Accounting', 'description': 'Financial planning, accounting, budgeting, and financial reporting', 'manager': robert},
        {'name': 'Engineering & Development', 'description': 'Software development, system architecture, and technical infrastructure', 'manager': maria},
        {'name': 'Operations & Support', 'description': 'Business operations, customer support, and process optimization', 'manager': david},
    ]
    
    for team_data in teams_data:
        try:
            team = Team.objects.create(**team_data)
            print(f'Team created: {team.name}')
            print(f'   Manager: {team.manager.first_name} {team.manager.last_name}')
        except Exception as e:
            print(f'Team {team_data["name"]} might already exist')
except Exception as e:
    print(f'Error creating teams: {e}')
EOF

    echo "Assigning team members..."
    django_exec shell << 'EOF'
from user.models import User
from team_manager.models import Team, TeamMembership

try:
    # Team assignments
    team_assignments = {
        'Finance & Accounting': ['jennifer.white', 'michael.brown', 'sarah.johnson', 'james.wilson', 'lisa.anderson'],
        'Engineering & Development': ['alex.garcia', 'emily.davis', 'ryan.miller', 'sophia.martinez', 'daniel.taylor'],
        'Operations & Support': ['natalie.clark', 'christopher.lee', 'amanda.harris'],
    }
    
    for team_name, usernames in team_assignments.items():
        try:
            team = Team.objects.get(name=team_name)
            print(f'Assigning members to {team_name}:')
            
            for username in usernames:
                try:
                    employee = User.objects.get(username=username)
                    membership, created = TeamMembership.objects.get_or_create(team=team, user=employee)
                    if created:
                        print(f'   {employee.first_name} {employee.last_name}')
                    else:
                        print(f'   {employee.first_name} {employee.last_name} already assigned')
                except User.DoesNotExist:
                    print(f'   Employee {username} not found')
        except Team.DoesNotExist:
            print(f'Team {team_name} not found')
except Exception as e:
    print(f'Error assigning teams: {e}')
EOF

    echo ""
    echo "Production seeding complete!"
    echo "Professional Business Structure Created:"
    echo "   - System Admin: admin / CHANGE_THIS_PASSWORD_IMMEDIATELY"
    echo "   - 3 Team Managers: SecureManager2024! (CHANGE IMMEDIATELY)"
    echo "   - 13 Employees: SecureEmployee2024! (CHANGE IMMEDIATELY)"
    echo "   - Email domain: @yourcompany.com (UPDATE TO REAL DOMAIN)"
    echo ""
    echo "CRITICAL SECURITY ACTIONS REQUIRED:"
    echo "   1. Change all default passwords immediately"
    echo "   2. Replace @yourcompany.com with actual company domain"
    echo "   3. Add real users through admin panel: http://localhost/admin/"
    echo ""
    
    # Add clock entries for production data
    echo "🕒 Adding historical clock entries for production users..."
    seed_clock_entries
}

# Main script logic
cd "$PROJECT_ROOT"

case "${1:-}" in
    "dev"|"development")
        check_docker
        seed_development
        show_status
        ;;
    "prod"|"production") 
        check_docker
        seed_production
        show_status
        ;;
    "clock")
        check_docker
        echo "🕒 Generating clock entries for existing users..."
        seed_clock_entries
        show_status
        ;;
    "reset")
        reset_database
        ;;
    "status")
        check_docker
        show_status
        ;;
    "help"|"-h"|"--help")
        show_usage
        ;;
    *)
        echo "❌ Invalid command: ${1:-}"
        echo ""
        show_usage
        exit 1
        ;;
esac