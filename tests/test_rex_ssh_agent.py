import io
import json
from unittest.mock import MagicMock

import pytest
from pydantic import ValidationError

from scripts import rex_ssh_agent


def envelope(kind, **payload):
    return {"type": kind, "payload": payload}


@pytest.mark.parametrize("host", ["helium", "hydrogen", "lithium"])
def test_forward_only_while_quail_is_attached(monkeypatch, host):
    quail = {
        "client_id": "client:quail",
        "info": {"kind": "app", "platform": "macos", "label": "Quail"},
        "connection_state": "connected",
        "session_ids": ["session:work"],
    }
    other = {
        **quail,
        "client_id": "client:other",
        "info": {**quail["info"], "label": "Other Mac"},
        "session_ids": ["session:other"],
    }

    def session_event(kind, **detail):
        return envelope(
            "session_event",
            session_id="session:work",
            event=envelope(kind, client_id=quail["client_id"], **detail),
        )

    listener = MagicMock()
    listener.__enter__.return_value = listener
    events = [
        session_event("client_connected"),
        session_event("client_connection_changed", connection_state="lost"),
        session_event("client_connection_changed", connection_state="connected"),
        session_event("client_disconnected"),
        session_event("client_connected"),
    ]
    listener.stdout = io.StringIO("\n".join(map(json.dumps, events)))
    listener.poll.return_value = None
    forwards = [MagicMock() for _ in range(3)]
    for process in forwards:
        process.poll.return_value = None
    spawn = MagicMock(side_effect=[listener, *forwards])
    monkeypatch.setattr(rex_ssh_agent.subprocess, "Popen", spawn)
    monkeypatch.setattr(
        rex_ssh_agent.subprocess,
        "check_output",
        lambda *args, **kwargs: json.dumps({"clients": [quail, other]}),
    )

    rex_ssh_agent.watch("rex", "/path/to/bitwarden.sock", host)

    command = [
        "rex",
        "-S",
        f"ssh://{host}",
        "forward",
        "ssh-agent",
        "-s",
        "session:work",
        "--agent",
        "/path/to/bitwarden.sock",
    ]
    assert spawn.call_args_list[0].args[0] == [
        *command[:3],
        "events",
        "--all",
        "--json",
    ]
    assert [call.args[0] for call in spawn.call_args_list[1:]] == [command] * 3
    for process in [listener, *forwards]:
        process.terminate.assert_called_once()


def test_unknown_events_are_ignored_but_malformed_attachments_are_rejected():
    clients = {"client:quail": set()}
    unknown = rex_ssh_agent.Event(type="future_event")
    assert not rex_ssh_agent.update_clients(clients, unknown)

    malformed = rex_ssh_agent.Event.model_validate(
        envelope(
            "session_event",
            session_id="session:work",
            event=envelope("client_connected", client_id=123),
        )
    )
    with pytest.raises(ValidationError, match="client_id"):
        rex_ssh_agent.update_clients(clients, malformed)

    assert clients == {"client:quail": set()}
