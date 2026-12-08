"""개인정보 동의 기록 (docs/api.md 의 GET · PUT /me/consent)"""

from services.consent import CONSENT_VERSION


def test_login_required(client):
    assert client.get("/me/consent").status_code == 401
    assert client.put("/me/consent", json={"version": CONSENT_VERSION}).status_code == 401


def test_agree_once_and_read_back(client, login, repo):
    before = client.get("/me/consent").json()
    assert before == {"current": CONSENT_VERSION, "version": None, "agreed_at": None}

    first = client.put("/me/consent", json={"version": CONSENT_VERSION})
    assert first.status_code == 200
    assert first.json()["version"] == CONSENT_VERSION and first.json()["agreed_at"]
    again = client.put("/me/consent", json={"version": CONSENT_VERSION}).json()
    assert again == first.json(), "같은 버전에 또 동의하면 처음 기록 그대로"
    assert len(repo.consents) == 1
    assert client.get("/me/consent").json() == first.json()


def test_old_version_is_400(client, login, repo):
    response = client.put("/me/consent", json={"version": "2000-01-01"})
    assert response.status_code == 400
    assert response.json()["detail"]["code"] == "old_version"
    assert repo.consents == []


def test_other_users_are_separate(client, login, repo):
    repo.add_consent("someone-else", CONSENT_VERSION)
    assert client.get("/me/consent").json()["version"] is None
