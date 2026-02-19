import pytest
from rest_framework.test import APIClient
from rest_framework import status


@pytest.mark.django_db
def test_health_check_api():
    """
    Teste l'endpoint de health check.
    """
    client = APIClient()
    response = client.get('/api/health/')

    assert response.status_code == status.HTTP_200_OK
    
    data = response.json()
    assert 'status' in data
    assert data['status'] == 'healthy'
    assert 'message' in data
    assert 'timestamp' in data
    assert 'version' in data


@pytest.mark.django_db
def test_test_data_api():
    """
    Teste l'endpoint de données de test.
    """
    client = APIClient()
    response = client.get('/api/test-data/')

    assert response.status_code == status.HTTP_200_OK

    data = response.json()
    assert 'users' in data
    assert 'server_time' in data
    assert len(data['users']) == 3
    assert data['users'][0]['name'] == 'John Doe'
    assert data['users'][0]['email'] == 'john@example.com'
