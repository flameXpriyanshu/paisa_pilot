from fastapi.testclient import TestClient

from app.main import app


def test_health_needs_no_auth():
    response = TestClient(app).get("/health")
    assert response.status_code == 200
    assert response.json() == {"status": "ok"}


def test_protected_endpoint_without_token_is_401():
    # No dependency overrides here: the real Firebase check runs and rejects.
    response = TestClient(app).get("/expenses")
    assert response.status_code == 401
    assert response.json()["error"]["code"] == "unauthorized"
    assert response.json()["error"]["message"] == "Please sign in again."


def test_malformed_bearer_token_is_401():
    response = TestClient(app).get("/expenses", headers={"Authorization": "Basic abc"})
    assert response.status_code == 401
