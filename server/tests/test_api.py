from tests.conftest import TOKEN, wav_bytes


def audio_file(**kw):
    return {"audio": ("clip.wav", wav_bytes(**kw), "audio/wav")}


def test_root_is_public_everything_else_needs_token(client):
    assert client.get("/", headers={"Authorization": ""}).status_code == 200
    assert client.get("/v1/health", headers={"Authorization": ""}).status_code == 401
    assert client.get("/v1/health", headers={"Authorization": "Bearer nope"}).status_code == 401
    assert (
        client.post(
            "/v1/compose",
            headers={"Authorization": "Bearer x"},
            json={"task": "grammar", "text": "a"},
        ).status_code
        == 401
    )


def test_health_reports_both_engines(client):
    body = client.get("/v1/health").json()
    assert body["ok"] and body["stt"]["loaded"] and body["llm"]["model_available"]


def test_exact_dictation_never_uses_llm(client, ollama):
    body = client.post("/v1/transcribe", files=audio_file()).json()
    assert body["text"] == "আমি কাল আসব" and body["language"] == "bn"
    assert body["ai_used"] is False and ollama.requests == []


def test_language_hint_passed_to_whisper(client, transcriber):
    client.post("/v1/transcribe", files=audio_file(), data={"language": "en"})
    assert transcriber.calls == ["en"]


def test_banglish_output_uses_romanize(client, ollama):
    ollama.reply = "ami kal ashbo"
    body = client.post("/v1/transcribe", files=audio_file(), data={"script": "banglish"}).json()
    assert body["text"] == "ami kal ashbo" and body["heard"] == "আমি কাল আসব"
    assert body["ai_used"] is True
    assert "Banglish" in ollama.requests[0]["messages"][0]["content"]


def test_spoken_otp_is_returned_but_not_sent_to_llm(client, transcriber, ollama):
    transcriber.text = "my OTP is 123456"
    transcriber.language = "en"
    body = client.post("/v1/transcribe", files=audio_file(), data={"cleanup": "true"}).json()
    assert body["sensitive"] is True and body["ai_used"] is False and ollama.requests == []


def test_bad_audio_and_options(client):
    bad = {"audio": ("x.wav", b"RIFF0000WAVEjunk", "audio/wav")}
    assert client.post("/v1/transcribe", files=bad).json()["error"]["code"] == "bad_audio"
    r = client.post("/v1/transcribe", files=audio_file(), data={"language": "fr"})
    assert r.status_code == 422


def test_stt_failure_is_503(client, transcriber):
    transcriber.fail = True
    r = client.post("/v1/transcribe", files=audio_file())
    assert r.status_code == 503 and r.json()["error"]["code"] == "stt_unavailable"


def test_voice_write_with_profile(client, ollama):
    ollama.reply = "Sir, ami aj ektu deri te ashbo."
    r = client.post(
        "/v1/voice",
        files=audio_file(),
        data={"task": "write", "profile": '{"style": "polite", "contact": {"name": "Boss"}}'},
    )
    body = r.json()
    assert r.status_code == 200 and body["text"] == "Sir, ami aj ektu deri te ashbo."
    system = ollama.requests[0]["messages"][0]["content"]
    assert "polite" in system and "Boss" in system


def test_voice_edit_needs_field_text(client):
    r = client.post("/v1/voice", files=audio_file(), data={"task": "edit"})
    assert r.json()["error"]["code"] == "no_text"


def test_voice_edit_sends_field_and_command(client, ollama, transcriber):
    transcriber.text = "make it Saturday"
    ollama.reply = "See you Saturday"
    body = client.post(
        "/v1/voice", files=audio_file(), data={"task": "edit", "field_text": "See you Friday"}
    ).json()
    assert body["text"] == "See you Saturday"
    user = ollama.requests[0]["messages"][1]["content"]
    assert "See you Friday" in user and "make it Saturday" in user


def test_voice_silence_returns_empty(client, transcriber, ollama):
    transcriber.text = ""
    body = client.post("/v1/voice", files=audio_file(), data={"task": "write"}).json()
    assert body["text"] == "" and ollama.requests == []


def test_compose_grammar_translate(client, ollama):
    ollama.reply = "I am going home."
    body = client.post("/v1/compose", json={"task": "grammar", "text": "i going home"}).json()
    assert body["text"] == "I am going home."
    client.post(
        "/v1/compose",
        json={"task": "translate", "text": "ami bari jacchi", "target_language": "en"},
    )
    assert "English" in ollama.requests[-1]["messages"][0]["content"]


def test_compose_refuses_sensitive_text(client, ollama):
    r = client.post("/v1/compose", json={"task": "grammar", "text": "password: abc123"})
    assert r.status_code == 422 and r.json()["error"]["code"] == "sensitive"
    assert ollama.requests == []


def test_compose_limits(client):
    assert client.post("/v1/compose", json={"task": "nope", "text": "a"}).status_code == 422
    assert client.post("/v1/compose", json={"task": "grammar", "text": " "}).status_code == 422
    r = client.post("/v1/compose", json={"task": "grammar", "text": "a" * 9000})
    assert r.status_code == 413


def test_llm_down_is_503(client, ollama):
    ollama.down = True
    r = client.post("/v1/compose", json={"task": "grammar", "text": "hello"})
    assert r.status_code == 503 and r.json()["error"]["code"] == "llm_unavailable"


def test_model_missing_is_explained(client, ollama):
    ollama.status_code = 404
    r = client.post("/v1/compose", json={"task": "grammar", "text": "hello"})
    assert "ollama pull" in r.json()["error"]["message"]


def test_replies(client, ollama):
    ollama.reply = '{"replies": ["Ji ammu, ashchi", "Ektu pore call dicchi", "Thik ache"]}'
    body = client.post(
        "/v1/replies",
        json={
            "messages": [{"sender": "Ammu", "text": "kokhon ashbi?"}],
            "profile": {"contact": {"name": "Ammu", "tone": "respectful"}},
        },
    ).json()
    assert body["replies"] == ["Ji ammu, ashchi", "Ektu pore call dicchi", "Thik ache"]
    assert ollama.requests[0]["format"] == "json"


def test_replies_refuse_otp_chats_and_need_incoming(client, ollama):
    r = client.post(
        "/v1/replies", json={"messages": [{"sender": "Bank", "text": "Your OTP is 998877"}]}
    )
    assert r.json()["error"]["code"] == "sensitive"
    r = client.post("/v1/replies", json={"messages": [{"text": "hi", "from_me": True}]})
    assert r.json()["replies"] == []
    assert ollama.requests == []


def test_token_constant_time_header_exact(client):
    r = client.get("/v1/health", headers={"Authorization": f"Bearer {TOKEN} "})
    assert r.status_code == 401
