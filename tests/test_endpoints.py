from fastapi.testclient import TestClient

from app.main import app


def test_root_message():
    client = TestClient(app)
    res = client.get("/")
    assert res.status_code == 200
    assert res.json() == {"message": "Bonjour de Aya - version 2"}


def test_health_ok():
    client = TestClient(app)
    res = client.get("/health")
    assert res.status_code == 200
    assert res.json() == {"ok": True}


def test_medicine():
    response = TestClient(app).get("/medicine")
    assert response.status_code == 200
    assert response.json() == {"ok": False}


def test_swagger_and_openapi():
    client = TestClient(app)
    assert client.get("/docs").status_code == 200
    response = client.get("/openapi.json")
    assert response.status_code == 200
    assert response.json()["info"]["title"] == app.title
    assert "/medicine" in response.json()["paths"]
