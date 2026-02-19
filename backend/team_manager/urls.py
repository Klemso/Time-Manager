from django.urls import path
from . import views

app_name = 'team_manager'

urlpatterns = [
    # Teams: list (with members) + create
    path('', views.TeamListCreateView.as_view(), name='team-list-create'),

    # Single team: update + delete (no GET here)
    path('<uuid:id>/', views.TeamDetailView.as_view(), name='team-detail'),

    # Membership management (POST add, DELETE remove) — body carries {"user_id": "<uuid>"}
    path('<uuid:team_id>/members/', views.TeamMembersView.as_view(), name='team-members-manage'),
]