#!/usr/bin/env python
"""
Development database seeding script for Time Manager
Creates fictional characters for development purposes
"""
import os
import django

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'config.settings')
django.setup()

from user.models import User
from team_manager.models import Team, TeamMembership

def seed_development():
    print("Loading fictional development data...")
    
    # Create development superuser
    print("Creating development superuser...")
    try:
        user = User.objects.create_superuser('dev-admin', 'admin@dev-timemanager.local', 'dev123', 
                                           first_name='Dev', last_name='Administrator', 
                                           phone='06 00 00 00 00', role='MANAGER')
        print(f'Dev Superuser created: {user}')
    except Exception as e:
        print(f'Dev Superuser might already exist: {e}')

    # Create fictional managers
    print("Creating fictional managers...")
    managers_data = [
        {'username': 'tony.stark', 'email': 'tony.stark@dev-timemanager.local', 'first_name': 'Tony', 'last_name': 'Stark', 'phone': '06 00 00 00 01'},
        {'username': 'hermione.granger', 'email': 'hermione.granger@dev-timemanager.local', 'first_name': 'Hermione', 'last_name': 'Granger', 'phone': '06 00 00 00 02'},
        {'username': 'tyrion.lannister', 'email': 'tyrion.lannister@dev-timemanager.local', 'first_name': 'Tyrion', 'last_name': 'Lannister', 'phone': '06 00 00 00 03'},
        {'username': 'steve.jobs', 'email': 'steve.jobs@dev-timemanager.local', 'first_name': 'Steve', 'last_name': 'Jobs', 'phone': '06 00 00 00 04'},
    ]

    for manager_data in managers_data:
        try:
            manager = User.objects.create_user(password='manager123', role='MANAGER', **manager_data)
            print(f'Manager created: {manager.first_name} {manager.last_name}')
        except Exception as e:
            print(f'Manager {manager_data["first_name"]} might already exist')

    # Create Avengers team
    print("Creating Avengers team...")
    avengers_employees = [
        {'username': 'peter.parker', 'email': 'peter.parker@dev-timemanager.local', 'first_name': 'Peter', 'last_name': 'Parker', 'phone': '06 00 00 00 05'},
        {'username': 'natasha.romanoff', 'email': 'natasha.romanoff@dev-timemanager.local', 'first_name': 'Natasha', 'last_name': 'Romanoff', 'phone': '06 00 00 00 06'},
        {'username': 'bruce.banner', 'email': 'bruce.banner@dev-timemanager.local', 'first_name': 'Bruce', 'last_name': 'Banner', 'phone': '06 00 00 00 07'},
    ]

    for employee_data in avengers_employees:
        try:
            employee = User.objects.create_user(password='avenger123', role='EMPLOYEE', **employee_data)
            print(f'Avenger: {employee.first_name} {employee.last_name}')
        except Exception as e:
            print(f'Avenger {employee_data["first_name"]} might already exist')

    # Create Hogwarts team
    print("Creating Hogwarts team...")
    hogwarts_employees = [
        {'username': 'harry.potter', 'email': 'harry.potter@dev-timemanager.local', 'first_name': 'Harry', 'last_name': 'Potter', 'phone': '06 00 00 00 08'},
        {'username': 'ron.weasley', 'email': 'ron.weasley@dev-timemanager.local', 'first_name': 'Ron', 'last_name': 'Weasley', 'phone': '06 00 00 00 09'},
        {'username': 'luna.lovegood', 'email': 'luna.lovegood@dev-timemanager.local', 'first_name': 'Luna', 'last_name': 'Lovegood', 'phone': '07 00 00 00 00'},
    ]

    for employee_data in hogwarts_employees:
        try:
            employee = User.objects.create_user(password='wizard123', role='EMPLOYEE', **employee_data)
            print(f'Wizard: {employee.first_name} {employee.last_name}')
        except Exception as e:
            print(f'Wizard {employee_data["first_name"]} might already exist')

    # Create fictional teams
    print("Creating fictional teams...")
    try:
        tony = User.objects.get(username='tony.stark')
        hermione = User.objects.get(username='hermione.granger')
        
        teams_data = [
            {'name': 'Avengers Initiative', 'description': 'Earth Mightiest Heroes - Frontend & Mobile Development', 'manager': tony},
            {'name': 'Hogwarts School of Code', 'description': 'Magic meets technology - Backend & API Development', 'manager': hermione},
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

    # Assign team members
    print("Assigning team members...")
    try:
        team_assignments = {
            'Avengers Initiative': ['peter.parker', 'natasha.romanoff', 'bruce.banner'],
            'Hogwarts School of Code': ['harry.potter', 'ron.weasley', 'luna.lovegood'],
        }
        
        for team_name, usernames in team_assignments.items():
            try:
                team = Team.objects.get(name=team_name)
                print(f'Assembling {team_name}:')
                
                for username in usernames:
                    try:
                        employee = User.objects.get(username=username)
                        membership, created = TeamMembership.objects.get_or_create(team=team, user=employee)
                        if created:
                            print(f'   {employee.first_name} {employee.last_name}')
                        else:
                            print(f'   {employee.first_name} {employee.last_name} already assigned')
                    except User.DoesNotExist:
                        print(f'   Character {username} not found')
            except Team.DoesNotExist:
                print(f'Team {team_name} not found')
    except Exception as e:
        print(f'Error assigning teams: {e}')

    print("\nDevelopment seeding complete!")
    print("Fictional Characters Loaded:")
    print("   - Admin: http://localhost/admin/ (dev-admin / dev123)")
    print("   - Managers: Tony Stark, Hermione Granger (manager123)")
    print("   - Avengers: Peter Parker, Natasha Romanoff, Bruce Banner (avenger123)")
    print("   - Wizards: Harry Potter, Ron Weasley, Luna Lovegood (wizard123)")
    print("   - Email domain: @dev-timemanager.local (clearly development)")

if __name__ == '__main__':
    seed_development()
