import signal
import subprocess
import sys

from pydantic import BaseModel


class ClientRef(BaseModel):
    client_id: str


class ClientInfo(BaseModel):
    kind: str = ""
    platform: str = ""
    label: str = ""


class Client(ClientRef):
    info: ClientInfo | None = None
    connection_state: str = ""
    session_ids: list[str] | None = None


class ClientList(BaseModel):
    clients: list[Client]


class ClientUpdate(BaseModel):
    client: Client


class Event(BaseModel):
    type: str
    payload: object = None


class SessionRef(BaseModel):
    session_id: str


class SessionEvent(SessionRef):
    event: Event


class ConnectionChange(ClientRef):
    connection_state: str


def update_client(clients: dict[str, set[str]], client: Client) -> bool:
    match client.info:
        case ClientInfo(kind="app", platform="macos", label=label) if (
            label.casefold() == "quail"
        ):
            clients[client.client_id] = (
                set(client.session_ids or [])
                if client.connection_state == "connected"
                else set()
            )
            return True
        case _:
            return clients.pop(client.client_id, None) is not None


def update_session(clients: dict[str, set[str]], session: SessionEvent) -> bool:
    match session.event:
        case Event(type="client_connected", payload=payload):
            client_id = ClientRef.model_validate(payload).client_id
            connected = True
        case Event(type="client_disconnected", payload=payload):
            client_id = ClientRef.model_validate(payload).client_id
            connected = False
        case Event(type="client_connection_changed", payload=payload):
            change = ConnectionChange.model_validate(payload)
            client_id = change.client_id
            connected = change.connection_state == "connected"
        case _:
            return False

    if (sessions := clients.get(client_id)) is None:
        return False
    if connected:
        sessions.add(session.session_id)
    else:
        sessions.discard(session.session_id)
    return True


def update_clients(clients: dict[str, set[str]], event: Event) -> bool:
    match event:
        case Event(type="client_joined" | "client_changed", payload=payload):
            return update_client(clients, ClientUpdate.model_validate(payload).client)
        case Event(type="client_left", payload=payload):
            client = ClientRef.model_validate(payload)
            return clients.pop(client.client_id, None) is not None
        case Event(type="session_destroyed", payload=payload):
            session_id = SessionRef.model_validate(payload).session_id
            for sessions in clients.values():
                sessions.discard(session_id)
            return True
        case Event(type="session_event", payload=payload):
            return update_session(clients, SessionEvent.model_validate(payload))
        case _:
            return False


def stop(process: subprocess.Popen) -> None:
    if process.poll() is None:
        process.terminate()
        try:
            process.wait(timeout=3)
        except subprocess.TimeoutExpired:
            process.kill()
            process.wait()


def watch(executable: str, agent: str, host: str) -> None:
    rex = [executable, "-S", f"ssh://{host}"]
    clients: dict[str, set[str]] = {}
    forwards: dict[str, subprocess.Popen] = {}

    def reconcile() -> None:
        # Client labels are display names. Don't guess if two clients claim Quail.
        wanted = next(iter(clients.values())) if len(clients) == 1 else set()
        for session in list(forwards):
            if session not in wanted or forwards[session].poll() is not None:
                stop(forwards.pop(session))
        for session in wanted - forwards.keys():
            forwards[session] = subprocess.Popen(
                [*rex, "forward", "ssh-agent", "-s", session, "--agent", agent],
                stdin=subprocess.DEVNULL,
            )

    with subprocess.Popen(
        [*rex, "events", "--all", "--json"], stdout=subprocess.PIPE, text=True
    ) as events:
        try:
            snapshot = subprocess.check_output(
                [*rex, "api", "call", "client.list", '{"kinds":["app"]}'], timeout=15
            )
            for client in ClientList.model_validate_json(snapshot).clients:
                update_client(clients, client)
            reconcile()
            assert events.stdout is not None
            # shortcut: retry a failed forward on the next matching Rex event, not in a timer loop.
            for line in events.stdout:
                if update_clients(clients, Event.model_validate_json(line)):
                    reconcile()
        finally:
            for process in forwards.values():
                stop(process)
            stop(events)


def terminate(_signum, _frame):
    raise SystemExit(0)


if __name__ == "__main__":
    signal.signal(signal.SIGTERM, terminate)
    watch(*sys.argv[1:])
