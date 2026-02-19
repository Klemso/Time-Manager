from django.urls import path
from .views import TimeClockViewSet

clocks_collection = TimeClockViewSet.as_view({"get": "list", "post": "create"})
clock_resource   = TimeClockViewSet.as_view({
    "get": "retrieve",
    "patch": "partial_update",
    "delete": "destroy",
})

urlpatterns = [
    path("", clocks_collection, name="clocks_collection"),      # GET /clocks, POST /clocks
    path("<uuid:pk>/", clock_resource, name="clock_detail"),    # GET/PATCH/DELETE /clocks/<uuid:pk>
]
