from django.urls import path
from . import views
from time_clock.views import TimeClockViewSet

urlpatterns = [
    # Collection
    path('', views.UsersView.as_view(), name='users_collection'),

    # Auth
    path('login/', views.UserLoginView.as_view(), name='login_user'),
    path('logout/', views.UserLogoutView.as_view(), name='logout_user'),
    path('token/refresh/', views.CustomTokenRefreshView.as_view(), name='token_refresh'),

    # Managers-only extras
    path('managers/', views.ManagersListView.as_view(), name='users_managers'),
    path('<uuid:user_id>/reactivate/', views.ReactivateUserView.as_view(), name='reactivate_user'),

    # Detail
    path('<uuid:user_id>/', views.UserDetailView.as_view(), name='user_detail'),

    # Clocks (permission-checked wrapper)
    path('<uuid:user_id>/clocks/', TimeClockViewSet.as_view({"get": "list"}), name='user_clock_list'),
]