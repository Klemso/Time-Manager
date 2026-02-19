from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import AllowAny
from rest_framework.response import Response
from rest_framework import status
from datetime import datetime
from django.db import connection
from django.core.cache import cache
import logging

logger = logging.getLogger(__name__)


@api_view(['GET'])
@permission_classes([AllowAny])  
def health_check(request):
    """
    Endpoint de test pour vérifier la communication backend/frontend
    Health check endpoint avec vérification de la base de données
    """
    health_status = {
        'status': 'healthy',
        'message': 'Backend is running successfully!',
        'timestamp': datetime.now().isoformat(),
        'version': '1.0.0',
        'database': 'unknown',
    }
    
    try:
        with connection.cursor() as cursor:
            cursor.execute("SELECT 1")
        health_status['database'] = 'ok'
    except Exception as e:
        health_status['database'] = 'error'
        health_status['status'] = 'unhealthy'
        logger.error(f"Database health check failed: {e}")
        return Response(health_status, status=status.HTTP_503_SERVICE_UNAVAILABLE)
    
    return Response(health_status, status=status.HTTP_200_OK)


@api_view(['GET'])
@permission_classes([AllowAny])
def test_data_view(request):
    """
    Endpoint qui renvoie des données de test
    """
    return Response({
        'users': [
            {'id': 1, 'name': 'John Doe', 'email': 'john@example.com'},
            {'id': 2, 'name': 'Jane Smith', 'email': 'jane@example.com'},
            {'id': 3, 'name': 'Bob Johnson', 'email': 'bob@example.com'},
        ],
        'server_time': datetime.now().isoformat()
    }, status=status.HTTP_200_OK)
