#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.14"
# dependencies = ["pydantic>=2.13,<3"]
# ///
"""Export Tempest LAN weather observations and storm events to Prometheus."""

import socket
import sqlite3
import sys
import time
from contextlib import closing
from dataclasses import dataclass, field
from datetime import datetime
from functools import partial
from http.server import BaseHTTPRequestHandler, HTTPServer
from threading import Thread
from typing import Annotated, Literal, cast

from pydantic import (
    AliasPath,
    BaseModel,
    Field,
    TypeAdapter,
    ValidationError,
    ValidatorFunctionWrapHandler,
    WrapValidator,
    model_validator,
)
from pydantic.types import OnErrorOmit

SECTORS = ("N", "NE", "E", "SE", "S", "SW", "W", "NW")
WEEK = 7 * 86400
STALE_AFTER = 180


def missing_if_invalid(
    value: object, validate: ValidatorFunctionWrapHandler
) -> float | None:
    # Keep the other readings when one measurement is invalid.
    try:
        return cast(float | None, validate(value))
    except ValidationError:
        return None


type Measurement = Annotated[
    float | None,
    Field(strict=True, gt=-1e12, lt=1e12),
    WrapValidator(missing_if_invalid),
]
type RainAmount = Annotated[
    float | None, Field(strict=True, ge=0, lt=1e12), WrapValidator(missing_if_invalid)
]
type Timestamp = Annotated[int, Field(strict=True, gt=0, lt=10**12)]
type Source = tuple[str, str]
type EventKind = Literal["rain_start", "lightning"]


class Observation(BaseModel):
    timestamp: Timestamp
    wind_speed: Measurement
    wind_gust: Measurement
    wind_direction: Measurement
    pressure: Measurement
    temperature: Measurement
    humidity: Measurement
    rain: RainAmount
    battery: Measurement

    @model_validator(mode="before")
    @classmethod
    def from_row(cls, row: object) -> dict[str, object]:
        # https://weatherflow.github.io/Tempest/api/udp/v171/
        if not isinstance(row, list) or len(row) < 18:
            raise ValueError("expected a Tempest observation row")
        return {
            "timestamp": row[0],
            "wind_speed": row[2],
            "wind_gust": row[3],
            "wind_direction": row[4],
            "pressure": row[6],
            "temperature": row[7],
            "humidity": row[8],
            "rain": row[12],
            "battery": row[16],
        }

    def measurements(self) -> tuple[tuple[str, float | None], ...]:
        return (
            ("tempest_wind_speed_meters_per_second", self.wind_speed),
            ("tempest_wind_gust_meters_per_second", self.wind_gust),
            ("tempest_pressure_hectopascals", self.pressure),
            ("tempest_temperature_celsius", self.temperature),
            ("tempest_humidity_percent", self.humidity),
            ("tempest_battery_volts", self.battery),
            ("tempest_wind_direction_degrees", self.wind_direction),
            ("tempest_rain_millimeters", self.rain),
        )


class StationPacket(BaseModel):
    serial_number: str | None = None
    hub_sn: str | None = None


class ObservationPacket(StationPacket):
    type: Literal["obs_st"]
    obs: list[OnErrorOmit[Observation]]


class StormPacket(StationPacket):
    type: Literal["evt_precip", "evt_strike"]
    timestamp: Timestamp = Field(validation_alias=AliasPath("evt", 0))

    @property
    def kind(self) -> EventKind:
        return "rain_start" if self.type == "evt_precip" else "lightning"


type Packet = ObservationPacket | StormPacket
PACKET: TypeAdapter[Packet] = TypeAdapter(
    Annotated[Packet, Field(discriminator="type")]
)


def decode(packet: bytes) -> Packet | None:
    try:
        return PACKET.validate_json(packet)
    except ValidationError:
        return None


def wind_sector(observation: Observation) -> str | None:
    direction, speed = observation.wind_direction, observation.wind_speed
    if (
        direction is not None
        and 0 <= direction <= 360
        and speed is not None
        and speed > 0
    ):
        return SECTORS[int((direction + 22.5) // 45) % 8]
    return None


def open_state(db: sqlite3.Connection) -> Source | None:
    db.execute(
        "CREATE TABLE IF NOT EXISTS rain (ts INTEGER PRIMARY KEY, mm REAL NOT NULL CHECK (mm >= 0))"
    )
    db.execute(
        "CREATE TABLE IF NOT EXISTS source (id INTEGER PRIMARY KEY CHECK (id = 1), ip TEXT NOT NULL, serial TEXT NOT NULL)"
    )
    return cast(
        Source | None,
        db.execute("SELECT ip, serial FROM source WHERE id = 1").fetchone(),
    )


def accept_source(
    db: sqlite3.Connection,
    pinned: Source | None,
    address: str,
    report: Packet,
    fresh_observation: bool,
) -> Source | None:
    serial = report.serial_number
    if pinned is not None:
        return pinned if pinned == (address, serial) else None
    hub = report.hub_sn
    if not (
        fresh_observation
        and isinstance(serial, str)
        and serial.startswith("ST-")
        and len(serial) > 3
        and isinstance(hub, str)
        and hub.startswith("HB-")
        and len(hub) > 3
    ):
        return None
    # shortcut: trust the first fresh station on the LAN; pre-pair or isolate the hub on an untrusted network.
    with db:
        db.execute("INSERT INTO source VALUES (1, ?, ?)", (address, serial))
    print(f"Paired with Tempest {serial!r} at {address}", flush=True)
    return address, serial


def record_rain(db: sqlite3.Connection, rows: list[Observation], now: float) -> None:
    with db:
        db.executemany(
            "INSERT OR IGNORE INTO rain VALUES (?, ?)",
            [(row.timestamp, row.rain) for row in rows if row.rain is not None],
        )
        db.execute("DELETE FROM rain WHERE ts <= ?", (now - WEEK,))


def rain_totals(db: sqlite3.Connection, now: float) -> dict[str, float]:
    midnight = datetime.fromtimestamp(now).replace(
        hour=0, minute=0, second=0, microsecond=0
    )
    last, today, week = cast(
        tuple[int | None, float | None, float | None],
        db.execute(
            "SELECT MAX(ts), SUM(mm) FILTER (WHERE ts > ?), SUM(mm) FROM rain WHERE ts > ? AND ts <= ?",
            (midnight.timestamp(), now - WEEK, now),
        ).fetchone(),
    )
    if last is None or now - last >= STALE_AFTER:
        return {}
    return {
        metric: value
        for metric, value in (
            ("tempest_rain_today_millimeters", today),
            ("tempest_rain_7d_millimeters", week),
        )
        if value is not None
    }


def exposition(observation: Observation, now: float) -> bytes:
    gauges: tuple[tuple[str, float | None], ...] = (
        ("tempest_observation_timestamp_seconds", observation.timestamp),
    )
    if now - observation.timestamp < STALE_AFTER:
        gauges += observation.measurements()
    return "".join(
        f"# TYPE {metric} gauge\n{metric} {value}\n"
        for metric, value in gauges
        if value is not None
    ).encode("ascii")


@dataclass
class WeatherMetrics:
    rain_db: str
    latest: Observation | None = None
    wind_counts: dict[str, int] = field(
        default_factory=lambda: dict.fromkeys(SECTORS, 0)
    )
    # shortcut: Prometheus samples the latest event of each type; store each event separately if exact strike history matters.
    storm_events: dict[EventKind, int] = field(
        default_factory=lambda: {"rain_start": 0, "lightning": 0}
    )

    def render(self, now: float) -> bytes:
        observation = self.latest
        with closing(sqlite3.connect(self.rain_db)) as reader:
            totals = rain_totals(reader, now)
        body = exposition(observation, now) if observation is not None else b""
        body += "".join(
            f"# TYPE {metric} gauge\n{metric} {value}\n"
            for metric, value in totals.items()
        ).encode("ascii")
        body += b"# TYPE tempest_wind_observations_total counter\n" + "".join(
            f'tempest_wind_observations_total{{sector="{sector}"}} {count}\n'
            for sector, count in self.wind_counts.items()
        ).encode("ascii")
        if observation is not None and now - observation.timestamp < STALE_AFTER:
            sector = wind_sector(observation)
            if sector and observation.wind_gust is not None:
                body += (
                    "# TYPE tempest_sector_gust_meters_per_second gauge\n"
                    f'tempest_sector_gust_meters_per_second{{sector="{sector}"}} {observation.wind_gust}\n'
                ).encode("ascii")
        return (
            body
            + b"# TYPE tempest_event_timestamp_seconds gauge\n"
            + "".join(
                f'tempest_event_timestamp_seconds{{event="{kind}"}} {timestamp}\n'
                for kind, timestamp in self.storm_events.items()
            ).encode("ascii")
        )


class MetricsHandler(BaseHTTPRequestHandler):
    timeout = 5

    def __init__(
        self,
        metrics: WeatherMetrics,
        request: socket.socket,
        address: tuple[str, int],
        server: HTTPServer,
    ):
        self.metrics = metrics
        super().__init__(request, address, server)

    def do_GET(self) -> None:
        if self.path != "/metrics":
            self.send_error(404)
            return
        body = self.metrics.render(time.time())
        self.send_response(200)
        self.send_header("Content-Type", "text/plain; version=0.0.4; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, format: str, *args: object) -> None:
        pass


def collect(
    udp: socket.socket,
    writer: sqlite3.Connection,
    pinned: Source | None,
    metrics: WeatherMetrics,
) -> None:
    while True:
        packet, (address, _) = udp.recvfrom(65535)
        if pinned is not None and address != pinned[0]:
            continue
        report = decode(packet)
        if report is None:
            continue
        now = time.time()
        rows = []
        if isinstance(report, ObservationPacket):
            rows = sorted(
                (row for row in report.obs if now - WEEK < row.timestamp <= now + 60),
                key=lambda row: row.timestamp,
            )
        fresh = pinned is None and any(
            now - row.timestamp < STALE_AFTER
            and any(value is not None for _, value in row.measurements())
            for row in rows
        )
        sender = accept_source(writer, pinned, address, report, fresh)
        if sender is None:
            continue
        pinned = sender
        if isinstance(report, StormPacket) and report.timestamp <= now + 60:
            metrics.storm_events[report.kind] = max(
                metrics.storm_events[report.kind], report.timestamp
            )
        if rows:
            record_rain(writer, rows, now)
        for row in rows:
            if metrics.latest is None or row.timestamp > metrics.latest.timestamp:
                if now - row.timestamp < STALE_AFTER and (sector := wind_sector(row)):
                    metrics.wind_counts[sector] += 1
                metrics.latest = row


def main(metrics_port: int, rain_db: str) -> None:
    metrics = WeatherMetrics(rain_db)
    with (
        closing(sqlite3.connect(rain_db)) as writer,
        socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as udp,
    ):
        pinned = open_state(writer)
        udp.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        udp.bind(("0.0.0.0", 50222))
        with HTTPServer(
            ("127.0.0.1", metrics_port), partial(MetricsHandler, metrics)
        ) as http:
            Thread(target=http.serve_forever, daemon=True).start()
            collect(udp, writer, pinned, metrics)


if __name__ == "__main__":
    main(int(sys.argv[1]), sys.argv[2])
