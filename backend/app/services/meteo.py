"""Open-Meteo weather data with Redis caching.

Fetches hourly cloud cover, direct radiation, and precipitation probability.
Cache is grid-rounded to ~5km (0.05°) — Paris fits in ~4 cells.
"""
import json
from datetime import date

import httpx
from redis.asyncio import Redis

OPEN_METEO_URL = "https://api.open-meteo.com/v1/forecast"

# Round coordinates to 0.05° grid for cache deduplication
GRID_RESOLUTION = 0.05

# Open-Meteo `cloud_cover` is TOTAL cloud cover: it counts thin, high cloud
# (cirrus) that the sun shines straight through. On clear "grand soleil" days
# with high cloud it can read 80-100% while direct sunlight is still strong,
# which made us wrongly label sunny terraces as "couvert". So we treat the
# direct beam as decisive: when direct radiation reaches the ground strongly
# (W/m² on the horizontal), the sky is sunny regardless of the cloud figure.
# A genuinely overcast sky has near-zero direct radiation, so this never turns
# a truly grey day into a sunny one.
STRONG_SUN_RADIATION = 250.0


def _round_to_grid(val: float) -> float:
    return round(round(val / GRID_RESOLUTION) * GRID_RESOLUTION, 3)


async def get_hourly_weather(
    lat: float,
    lon: float,
    target_date: date,
    redis: Redis | None = None,
) -> dict[str, dict]:
    """Fetch hourly weather for a location and date.

    Returns dict keyed by "HH:MM" with values:
        {"cloud_cover": int, "direct_radiation": float, "precipitation_probability": int}
    """
    lat_grid = _round_to_grid(lat)
    lon_grid = _round_to_grid(lon)
    cache_key = f"meteo:{lat_grid}:{lon_grid}:{target_date.isoformat()}"

    # Try Redis cache
    if redis:
        cached = await redis.get(cache_key)
        if cached:
            return json.loads(cached)

    # Fetch from Open-Meteo
    params = {
        "latitude": lat_grid,
        "longitude": lon_grid,
        "hourly": "cloud_cover,direct_radiation,precipitation_probability,uv_index",
        "timezone": "Europe/Paris",
        "start_date": target_date.isoformat(),
        "end_date": target_date.isoformat(),
    }

    async with httpx.AsyncClient(timeout=10.0) as client:
        resp = await client.get(OPEN_METEO_URL, params=params)
        resp.raise_for_status()
        data = resp.json()

    # Reshape into {hour: {cloud_cover, direct_radiation, precipitation_probability}}
    hourly: dict[str, dict] = {}
    times = data["hourly"]["time"]
    cloud = data["hourly"]["cloud_cover"]
    radiation = data["hourly"]["direct_radiation"]
    precip = data["hourly"]["precipitation_probability"]
    uv = data["hourly"]["uv_index"]

    for i, time_str in enumerate(times):
        hour_key = time_str.split("T")[1][:5]  # "HH:MM"
        hourly[hour_key] = {
            "cloud_cover": cloud[i],
            "direct_radiation": radiation[i],
            "precipitation_probability": precip[i],
            "uv_index": uv[i],
        }

    # Cache for 1 hour
    if redis:
        await redis.set(cache_key, json.dumps(hourly), ex=3600)

    return hourly


def weather_status(cloud_cover: int, direct_radiation: float | None = None) -> str:
    """Classify weather from cloud cover, corrected by direct radiation.

    Cloud cover alone over-reports overcast on days with thin high cloud, so a
    strong direct beam (the sun visibly hitting the ground) wins over a high
    cloud_cover reading.
    """
    if direct_radiation is not None and direct_radiation >= STRONG_SUN_RADIATION:
        return "degage"
    if cloud_cover > 80:
        return "couvert"
    if cloud_cover > 50:
        return "mitige"
    return "degage"


def _effective_cloud_cover(hour: dict) -> float:
    """Cloud cover corrected for a strong direct beam.

    A strong direct beam means the sun visibly reaches the ground, so we treat
    the sky as clear regardless of the (thin-cloud-inflated) cloud_cover figure.
    """
    cloud = hour.get("cloud_cover", 50)
    if hour.get("direct_radiation", 0.0) >= STRONG_SUN_RADIATION:
        return 0.0
    return cloud


def weather_summary(hourly: dict[str, dict], lang: str = "fr") -> str:
    """Generate a short weather summary for the day."""
    from app.i18n import tr

    if not hourly:
        return tr("weather_no_forecast", lang)

    morning = [_effective_cloud_cover(hourly.get(f"{h:02d}:00", {})) for h in range(8, 12)]
    afternoon = [_effective_cloud_cover(hourly.get(f"{h:02d}:00", {})) for h in range(12, 18)]

    avg_morning = sum(morning) / max(len(morning), 1)
    avg_afternoon = sum(afternoon) / max(len(afternoon), 1)

    parts = []
    if avg_morning < 30:
        parts.append(tr("weather_morning_sunny", lang))
    elif avg_morning < 60:
        parts.append(tr("weather_morning_mixed", lang))
    else:
        parts.append(tr("weather_morning_cloudy", lang))

    if avg_afternoon < 30:
        parts.append(tr("weather_afternoon_clear", lang))
    elif avg_afternoon < 60:
        parts.append(tr("weather_afternoon_mixed", lang))
    else:
        parts.append(tr("weather_afternoon_cloudy", lang))

    return ", ".join(parts)
