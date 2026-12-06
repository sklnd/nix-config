import json
import sqlite3
from contextlib import closing
from datetime import datetime, timedelta
from pathlib import Path

import pytest

from scripts.tempest_exporter import (
    Observation,
    ObservationPacket,
    StormPacket,
    accept_source,
    decode,
    exposition,
    open_state,
    rain_totals,
    record_rain,
    wind_sector,
)

# Example obs_st observation from the Tempest UDP reference.
ROW = [
    1588948614,
    0.18,
    0.22,
    0.27,
    144,
    6,
    1017.6,
    22.37,
    50.26,
    328,
    0.03,
    3,
    0,
    0,
    0,
    0,
    2.410,
    1,
]


def test_observation_and_stale_metrics() -> None:
    packet = decode(json.dumps({"type": "obs_st", "obs": [ROW]}).encode())
    assert isinstance(packet, ObservationPacket)
    (observation,) = packet.obs
    assert observation.timestamp == ROW[0]
    assert dict(observation.measurements()) == {
        "tempest_wind_speed_meters_per_second": 0.22,
        "tempest_wind_gust_meters_per_second": 0.27,
        "tempest_pressure_hectopascals": 1017.6,
        "tempest_temperature_celsius": 22.37,
        "tempest_humidity_percent": 50.26,
        "tempest_battery_volts": 2.41,
        "tempest_wind_direction_degrees": 144,
        "tempest_rain_millimeters": 0,
    }
    assert b"tempest_temperature_celsius 22.37\n" in exposition(
        observation, ROW[0] + 179
    )
    assert exposition(observation, ROW[0] + 180) == (
        b"# TYPE tempest_observation_timestamp_seconds gauge\n"
        b"tempest_observation_timestamp_seconds 1588948614\n"
    )


@pytest.mark.parametrize("bad_gust", [True, 1e12, float("inf"), float("nan")])
def test_bad_fields_and_rows_do_not_hide_valid_readings(bad_gust: bool | float) -> None:
    row: list[object] = [*ROW]
    row[2], row[3], row[7], row[8], row[12] = 0, bad_gust, None, "54", -1
    invalid_timestamp = ["1588948614", *ROW[1:]]
    packet = decode(
        json.dumps(
            {"type": "obs_st", "obs": [row, invalid_timestamp, None, [1, 2]]}
        ).encode()
    )
    assert isinstance(packet, ObservationPacket)
    (observation,) = packet.obs
    assert observation.wind_speed == 0
    assert observation.wind_gust is None
    assert observation.temperature is None
    assert observation.humidity is None
    assert observation.rain is None
    assert observation.pressure == 1017.6


@pytest.mark.parametrize(
    "packet",
    [
        b"\xff",
        b"{",
        b"null",
        b'{"type":"rapid_wind","ob":[1,2,3]}',
        b'{"type":"obs_st","obs":null}',
        b'{"type":"evt_strike","evt":[true,27,3848]}',
        b'{"type":"evt_precip","evt":[]}',
        b'{"type":"evt_precip","evt":"1588948614"}',
        b'{"type":"evt_precip","evt":["1588948614"]}',
        b'{"type":[],"evt":[1]}',
    ],
)
def test_ignores_unusable_packets(packet: bytes) -> None:
    assert decode(packet) is None


@pytest.mark.parametrize(
    ("direction", "speed", "sector"),
    [(359, 1, "N"), (22.5, 1, "NE"), (144, 0, None), (-1, 1, None)],
)
def test_wind_bearing(direction: float, speed: float, sector: str | None) -> None:
    row = ROW.copy()
    row[2], row[4] = speed, direction
    assert wind_sector(Observation.model_validate(row)) == sector


def test_storm_event_timestamps() -> None:
    strike = decode(b'{"type":"evt_strike","evt":[1588948614,27,3848]}')
    rain = decode(b'{"type":"evt_precip","evt":[1588948614]}')
    assert isinstance(strike, StormPacket)
    assert isinstance(rain, StormPacket)
    assert (strike.kind, strike.timestamp) == ("lightning", 1588948614)
    assert (rain.kind, rain.timestamp) == ("rain_start", 1588948614)


def test_rain_totals_deduplicate_persist_and_reset_at_local_midnight(
    tmp_path: Path,
) -> None:
    day = datetime(2024, 7, 1)
    midnight = int(day.timestamp())
    now = midnight + 120
    rows = []
    for timestamp, rain in [(midnight, 1), (midnight + 60, 2), (now - 7 * 86400, 4)]:
        row = ROW.copy()
        row[0], row[12] = timestamp, rain
        rows.append(Observation.model_validate(row))
    path = tmp_path / "rain.sqlite3"
    with closing(sqlite3.connect(path)) as db:
        assert open_state(db) is None
        assert rain_totals(db, now) == {}
        record_rain(db, rows, now)
    with closing(sqlite3.connect(path)) as db:
        record_rain(db, rows, now)
        assert rain_totals(db, now) == {
            "tempest_rain_today_millimeters": 2,
            "tempest_rain_7d_millimeters": 3,
        }
        assert rain_totals(db, now + 119)["tempest_rain_today_millimeters"] == 2
        assert rain_totals(db, now + 120) == {}
        tomorrow = int((day + timedelta(days=1)).timestamp())
        row = ROW.copy()
        row[0], row[12] = tomorrow - 30, 1
        record_rain(db, [Observation.model_validate(row)], tomorrow)
        assert rain_totals(db, tomorrow) == {"tempest_rain_7d_millimeters": 4}


def test_first_fresh_station_is_pinned_across_restarts(tmp_path: Path) -> None:
    path = tmp_path / "rain.sqlite3"
    station = ObservationPacket(
        type="obs_st", serial_number="ST-123", hub_sn="HB-456", obs=[]
    )
    anonymous = ObservationPacket(type="obs_st", obs=[])
    wrong_station = ObservationPacket(
        type="obs_st", serial_number="ST-789", hub_sn="HB-456", obs=[]
    )
    hub = "192.0.2.1"
    other = "192.0.2.2"
    with closing(sqlite3.connect(path)) as db:
        pinned = open_state(db)
        assert accept_source(db, pinned, other, station, False) is None
        assert accept_source(db, pinned, other, anonymous, True) is None
        assert accept_source(db, pinned, hub, station, True) == (hub, "ST-123")
    with closing(sqlite3.connect(path)) as db:
        pinned = open_state(db)
        assert pinned == (hub, "ST-123")
        assert accept_source(db, pinned, other, station, True) is None
        assert accept_source(db, pinned, hub, wrong_station, True) is None
        assert accept_source(db, pinned, hub, station, False) == pinned
