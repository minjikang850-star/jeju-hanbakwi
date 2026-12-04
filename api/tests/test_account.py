"""계정 삭제 (docs/api.md 의 DELETE /me)"""

from services.consent import CONSENT_VERSION


def fill(repo, user_id):
    repo.add_my_course(user_id, "동쪽 바당길", [1, 3])
    repo.add_saved_place(user_id, 1, "함덕해수욕장")
    repo.add_consent(user_id, CONSENT_VERSION)
    repo.add_chat_usage(user_id, "free")


def test_login_required(client, repo):
    assert client.delete("/me").status_code == 401
    assert repo.deleted_users == []


def test_deletes_my_records_and_login(client, login, repo):
    fill(repo, login)
    response = client.delete("/me")
    assert response.status_code == 204
    assert repo.deleted_users == [login]
    assert repo.list_my_courses(login) == []
    assert repo.list_saved_places(login) == []
    assert repo.get_consent(login) is None
    assert repo.count_chat_usage(login) == 0


def test_other_users_are_kept(client, login, repo):
    fill(repo, login)
    fill(repo, "someone-else")
    assert client.delete("/me").status_code == 204
    assert repo.deleted_users == [login]
    assert len(repo.list_my_courses("someone-else")) == 1
    assert len(repo.list_saved_places("someone-else")) == 1
    assert repo.get_consent("someone-else") is not None
    assert repo.count_chat_usage("someone-else") == 1


def test_auth_delete_fails_is_502(client, login, repo):
    fill(repo, login)
    repo.fail_auth_delete = True
    response = client.delete("/me")
    assert response.status_code == 502
    assert response.json()["detail"]["code"] == "delete_failed"
    # 다시 시도하면 마저 지워짐
    repo.fail_auth_delete = False
    assert client.delete("/me").status_code == 204
    assert repo.deleted_users == [login]


def test_consent_route_still_works(client, login):
    """/me 와 /me/consent 가 서로 가리지 않음"""
    assert client.get("/me/consent").status_code == 200
