from django.urls import path
from .views import PersonalKPIView, TeamKPIView

app_name = 'reports'

urlpatterns = [
    # Personal KPI - Accessible by ALL users (employees & managers)
    path('personal/', PersonalKPIView.as_view(), name='reports_personal_kpi'),
    
    # Team KPI - Accessible ONLY by MANAGERS
    path('team/', TeamKPIView.as_view(), name='reports_team_kpi'),
]
