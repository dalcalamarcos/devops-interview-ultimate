from django.http import JsonResponse
from django.urls import path, include

urlpatterns = [
    # No consulta la base: una caída de Postgres no debe reiniciar los contenedores del backend.
    path("api/health", lambda request: JsonResponse({"status": "ok"})),
    path("api/users/", include(("api.routers", "api"), namespace="api")),
]
